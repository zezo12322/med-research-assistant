import 'dart:convert';
import 'dart:io';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:med_research_assistant/core/database/encrypted_database.dart';
import 'package:med_research_assistant/core/database/legacy_research_source.dart';
import 'package:med_research_assistant/core/storage/credential_store.dart';
import 'package:med_research_assistant/core/storage/data_cipher.dart';
import 'package:med_research_assistant/core/storage/scoped_storage.dart';
import 'package:med_research_assistant/core/storage/storage_adapters.dart';
import '../test/helpers/legacy_database_fixture.dart';
import '../test/helpers/memory_storage.dart' show legacyPin;

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

Object? canonical(Object? value) {
  if (value is Map) {
    final keys = value.keys.cast<String>().toList()..sort();
    return {for (final key in keys) key: canonical(value[key])};
  }
  if (value is List) return value.map(canonical).toList();
  return value;
}

Future<String> digest(String value) async =>
    base64Encode((await Sha256().hash(utf8.encode(value))).bytes);

/// Native-only acceptance target. Every file/key/preference is test-namespaced.
/// Host automation installs it under a separate .upgradetest application ID.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const runId = String.fromEnvironment('UPGRADE_RUN_ID');
  const phase = String.fromEnvironment('UPGRADE_PHASE');
  if (!RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(runId) ||
      !['seed', 'verify', 'reopen'].contains(phase)) {
    runApp(const MaterialApp(
        home: Scaffold(
            body: Center(
                child: Text(
                    'Use the native acceptance runner with a unique test run ID.')))));
    return;
  }
  final parent = await getApplicationDocumentsDirectory();
  final directory = Directory('${parent.path}/upgrade_acceptance/$runId');
  await directory.create(recursive: true);
  const prefix = 'research.acceptance.$runId.';
  final secrets = ScopedSecretStore(const PlatformSecretStore(), prefix);
  final old = ScopedLegacyPreferences(SharedLegacyPreferences(), prefix);
  final source = LegacyResearchSource(directory.path, old);
  EncryptedDatabase? database;
  final checks = <String>[];
  var passed = false;
  String? failure;
  try {
    final expectedFile = File('${directory.path}/expected-synthetic.json');
    final proofFile = File('${directory.path}/verified-proof.json');
    if (phase == 'seed') {
      check(!await source.exists && !await expectedFile.exists(),
          'Refusing to overwrite an existing acceptance fixture');
      check(await secrets.read(DataCipher.keyName) == null,
          'Test key namespace already in use');
      await seedLegacyDatabase(directory.path);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
          '${prefix}encrypted_user_pin', legacyPin('2468'));
      final draft = {
        'field-0': 'Invented Android draft',
        'field-1': -3.5,
        'field-4': false,
        'empty': null
      };
      await preferences.setString(
          '${prefix}draft_project-alpha', jsonEncode(draft));
      await secrets.write('restart-probe', 'synthetic-probe-v1');
      check(await secrets.read('restart-probe') == 'synthetic-probe-v1',
          'Native OS secret write/read failed');
      await expectedFile.writeAsString(
          jsonEncode({'database': await source.readDatabase(), 'draft': draft}),
          flush: true);
      checks.addAll([
        'native legacy Isar fixture created',
        'synthetic legacy PIN/draft created',
        'native secure-store probe verified'
      ]);
    } else {
      check(await expectedFile.exists(), 'Missing fixture from prior process');
      check(await secrets.read('restart-probe') == 'synthetic-probe-v1',
          'Native OS secret did not survive process restart');
      final expected =
          jsonDecode(await expectedFile.readAsString()) as Map<String, dynamic>;
      final credentials = CredentialStore(secrets, old);
      check(await credentials.readPin() == '2468',
          'Original PIN was not preserved');
      database = await EncryptedDatabase.open(
          directory: directory.path, secrets: secrets, legacy: source);
      final state = database.snapshot();
      for (final table in ['projects', 'fields', 'entries', 'values']) {
        check(
            jsonEncode(canonical(state[table])) ==
                jsonEncode(canonical((expected['database'] as Map)[table])),
            'Migrated table mismatch: $table');
      }
      check(
          jsonEncode(canonical(await database.readDraft('project-alpha'))) ==
              jsonEncode(canonical(expected['draft'])),
          'Draft mismatch');
      check(
          !await source.exists, 'Verified legacy database was not cleaned up');
      check((await old.keys()).isEmpty, 'Verified legacy preferences remain');
      final key = await secrets.read(DataCipher.keyName);
      check(key != null, 'Encrypted database key missing');
      final proof = {
        'keyDigest': await digest(key!),
        'dataDigest': await digest(jsonEncode(canonical(state)))
      };
      if (phase == 'verify') {
        await proofFile.writeAsString(jsonEncode(proof), flush: true);
      } else {
        check(await proofFile.exists(),
            'Missing proof from prior verified process');
        check(
            jsonEncode(canonical(jsonDecode(await proofFile.readAsString()))) ==
                jsonEncode(canonical(proof)),
            'Key/data changed after force-stop and reopen');
      }
      checks.addAll([
        'native secure-store persisted across process restart',
        'original PIN preserved',
        'all records/IDs/dates/links preserved',
        'draft preserved',
        'legacy plaintext source cleaned after verification',
        'encrypted database reopened with original key'
      ]);
    }
    passed = true;
  } catch (error) {
    // The fixtures are synthetic, but do not export raw files or secret values.
    failure = error.toString();
  } finally {
    await database?.close();
  }
  await File('${directory.path}/result-$phase.json').writeAsString(
      jsonEncode({
        'runId': runId,
        'phase': phase,
        'passed': passed,
        'checks': checks,
        'failure': failure
      }),
      flush: true);
  runApp(MaterialApp(
      home: Scaffold(
          body: Center(
              child: Text(
                  'Synthetic acceptance $phase: ${passed ? 'PASS' : 'FAIL'}')))));
}
