import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:med_research_assistant/core/database/encrypted_database.dart';
import 'package:med_research_assistant/core/database/legacy_research_source.dart';
import 'package:med_research_assistant/core/database/secure_payload.dart';
import 'package:med_research_assistant/core/storage/data_cipher.dart';
import 'package:med_research_assistant/features/projects/data/repositories/projects_repository.dart';
import 'package:med_research_assistant/features/projects/data/models/project_model.dart';
import 'helpers/legacy_database_fixture.dart';
import 'helpers/memory_storage.dart';

bool containsBytes(List<int> source, List<int> pattern) {
  for (var i = 0; i <= source.length - pattern.length; i++) {
    var equal = true;
    for (var j = 0; j < pattern.length; j++) {
      if (source[i + j] != pattern[j]) {
        equal = false;
        break;
      }
    }
    if (equal) return true;
  }
  return false;
}

void main() {
  late Directory directory;
  late MemorySecrets secrets;
  late MemoryPreferences preferences;
  late LegacyResearchSource legacy;
  EncryptedDatabase? opened;
  Future<EncryptedDatabase> open({Future<void> Function(String)? hook}) async {
    opened = await EncryptedDatabase.open(
        directory: directory.path,
        secrets: secrets,
        legacy: legacy,
        migrationHook: hook);
    return opened!;
  }

  Future<String> readEnvelope() async {
    final db = await Isar.open([SecurePayloadSchema],
        directory: directory.path,
        name: EncryptedDatabase.name,
        inspector: false);
    try {
      return (await db.securePayloads.get(1))!.envelope;
    } finally {
      await db.close();
    }
  }

  setUpAll(() async {
    // Tests below use real native Isar files, never mocked database contents.
    await Isar.initializeIsarCore(download: true);
  });
  test('changed legacy database blocks cleanup and preserves both copies',
      () async {
    await expectLater(open(hook: (phase) async {
      if (phase == 'beforeCleanup') throw StateError('Synthetic interruption');
    }), throwsStateError);
    final sealed = await readEnvelope();
    final native = await Isar.open(LegacyResearchSource.schemas,
        directory: directory.path, inspector: false, relaxedDurability: false);
    final project = (await native.projectModels.where().findAll()).first;
    project.name = 'Synthetic newer legacy edit';
    await native.writeTxn(() => native.projectModels.put(project));
    await native.close();
    await expectLater(open(), throwsStateError);
    expect(await legacy.exists, isTrue);
    expect(await readEnvelope(), sealed);
  });

  test('wrong key cannot overwrite the existing encrypted database', () async {
    final db = await open();
    await db.close();
    opened = null;
    final sealed = await readEnvelope();
    final correctKey = secrets.values[DataCipher.keyName]!;
    secrets.values[DataCipher.keyName] = base64Encode(List<int>.filled(32, 7));
    await expectLater(open(), throwsA(isA<Exception>()));
    expect(await readEnvelope(), sealed);
    secrets.values[DataCipher.keyName] = correctKey;
    expect((await open()).snapshot()['projects'], hasLength(2));
  });

  test('lost encrypted file is not silently replaced with an empty database',
      () async {
    final db = await open();
    await db.close();
    opened = null;
    final file = File('${directory.path}/${EncryptedDatabase.name}.isar');
    await file.delete();
    await expectLater(open(), throwsStateError);
    expect(await file.exists(), isFalse);
  });

  test('failed updates do not publish partial in-memory or persistent data',
      () async {
    final db = await open();
    final before = db.snapshot();
    await expectLater(db.transact<void>((state) {
      state['drafts'] = <String, dynamic>{};
      throw StateError('Synthetic failure');
    }), throwsStateError);
    expect(db.snapshot(), before);
    await db.saveDraft('retry', {'synthetic': 'recovered queue'});
    expect(await db.readDraft('retry'), {'synthetic': 'recovered queue'});
  });

  test('concurrent first key reads create a single immutable master key',
      () async {
    final ciphers = await Future.wait(List.generate(
        8, (_) => DataCipher.load(secrets, encryptedFileExists: false)));
    final expected = await ciphers.first.key.extractBytes();
    for (final cipher in ciphers) {
      expect(await cipher.key.extractBytes(), expected);
    }
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('research-security-');
    secrets = MemorySecrets();
    preferences = MemoryPreferences({
      'draft_project-alpha': jsonEncode({
        'field-0': 'Synthetic draft محفوظ',
        'field-1': -3.5,
        'field-4': false,
        'empty': null
      }),
      'unrelated': 'kept'
    });
    legacy = LegacyResearchSource(directory.path, preferences);
    await seedLegacyDatabase(directory.path);
  });
  tearDown(() async {
    await opened?.close();
    opened = null;
    for (final name in Isar.instanceNames.toList()) {
      await Isar.getInstance(name)?.close();
    }
    await directory.delete(recursive: true);
  });

  test(
      'real Isar records, IDs, dates, flags, links and drafts survive migration and reopen',
      () async {
    final original = await legacy.readDatabase();
    final originalDraft =
        jsonDecode(preferences.values['draft_project-alpha']!);
    expect(
        containsBytes(
            await File('${directory.path}/default.isar').readAsBytes(),
            utf8.encode(syntheticMarker)),
        isTrue);
    final db = await open();
    final state = db.snapshot();
    for (final table in ['projects', 'fields', 'entries', 'values']) {
      expect(state[table], original![table], reason: table);
    }
    expect(await db.readDraft('project-alpha'), originalDraft);
    expect(await legacy.exists, isFalse);
    expect(preferences.values, {'unrelated': 'kept'});
    final repo = ProjectsRepository(database: db);
    expect((await repo.getProject('project-alpha'))!.id, 51);
    expect(
        (await repo.getProjectEntries('project-alpha'))
            .single
            .fieldValues
            .length,
        6);
    expect((await repo.getEntryValues('entry-alpha'))['field-5']!.imagePath,
        '/synthetic/image-reference.png');
    expect((await repo.watchAllProjects().first).length, 1);
    final key = secrets.values[DataCipher.keyName];
    await db.close();
    opened = null;
    final reopened = await open();
    expect(reopened.snapshot(), state);
    expect(secrets.values[DataCipher.keyName], key);
    for (final file in directory.listSync().whereType<File>()) {
      final bytes = await file.readAsBytes();
      for (final plain in [
        syntheticMarker,
        'project-alpha',
        'Synthetic draft',
        key!
      ]) {
        expect(containsBytes(bytes, utf8.encode(plain)), isFalse,
            reason: file.path);
        expect(
            containsBytes(bytes,
                plain.codeUnits.expand((v) => [v & 255, v >> 8]).toList()),
            isFalse);
      }
    }
  });

  for (final phase in ['beforeCommit', 'afterCommit', 'beforeCleanup']) {
    test(
        'interruption at $phase retains source and can be resumed without duplicate import',
        () async {
      final original = await legacy.readDatabase();
      await expectLater(open(hook: (current) async {
        if (current == phase) throw StateError('Synthetic interruption');
      }), throwsStateError);
      expect(await legacy.exists, isTrue);
      expect((await legacy.readDatabase())!['values'], original!['values']);
      expect(preferences.values.containsKey('draft_project-alpha'), isTrue);
      final oldKey = secrets.values[DataCipher.keyName];
      final resumed = await open();
      expect(resumed.snapshot()['projects'], original['projects']);
      expect(resumed.snapshot()['values'], original['values']);
      expect(secrets.values[DataCipher.keyName], oldKey);
      expect(await legacy.exists, isFalse);
    });
  }

  test('cleanup failure resumes from the verified encrypted copy', () async {
    final original = await legacy.readDatabase();
    preferences.failRemove = true;
    await expectLater(open(), throwsStateError);
    expect(preferences.values.containsKey('draft_project-alpha'), isTrue);
    preferences.failRemove = false;
    final db = await open();
    expect(db.snapshot()['values'], original!['values']);
    expect(await db.readDraft('project-alpha'), isNotNull);
    expect(preferences.values, {'unrelated': 'kept'});
  });

  test('changed legacy draft blocks cleanup and preserves both versions',
      () async {
    await expectLater(open(hook: (phase) async {
      if (phase == 'beforeCleanup') throw StateError('Synthetic interruption');
    }), throwsStateError);
    final envelope = await readEnvelope();
    preferences.values['draft_project-alpha'] =
        jsonEncode({'new': 'Synthetic newer draft'});
    await expectLater(open(), throwsStateError);
    expect(await legacy.exists, isTrue);
    expect(await readEnvelope(), envelope);
    expect(preferences.values['draft_project-alpha'], contains('newer draft'));
  });

  test('malformed source draft is not discarded or replaced by empty data',
      () async {
    preferences.values['draft_project-alpha'] = 'invalid synthetic JSON';
    await expectLater(open(), throwsA(isA<FormatException>()));
    expect(await legacy.exists, isTrue);
    expect(preferences.values['draft_project-alpha'], 'invalid synthetic JSON');
  });

  test('missing keystore key cannot silently create a replacement database',
      () async {
    final db = await open();
    await db.close();
    opened = null;
    final envelope = await readEnvelope();
    secrets.values.remove(DataCipher.keyName);
    await expectLater(open(), throwsStateError);
    expect(secrets.values.containsKey(DataCipher.keyName), isFalse);
    expect(await readEnvelope(), envelope);
  });

  test('keystore write failure leaves the legacy database and drafts untouched',
      () async {
    secrets.failWriteKey = DataCipher.keyName;
    await expectLater(open(), throwsStateError);
    expect(await legacy.exists, isTrue);
    expect(preferences.values.containsKey('draft_project-alpha'), isTrue);
    expect(
        await File('${directory.path}/${EncryptedDatabase.name}.isar').exists(),
        isFalse);
  });

  test('authentication detects destination tampering without resetting it',
      () async {
    final db = await open();
    await db.close();
    opened = null;
    final native = await Isar.open([SecurePayloadSchema],
        directory: directory.path,
        name: EncryptedDatabase.name,
        inspector: false);
    final payload = (await native.securePayloads.get(1))!;
    final envelope = jsonDecode(payload.envelope) as Map<String, dynamic>;
    final mac = base64Decode(envelope['mac'] as String);
    mac[0] ^= 1;
    envelope['mac'] = base64Encode(mac);
    payload.envelope = jsonEncode(envelope);
    await native.writeTxn(() => native.securePayloads.put(payload));
    await native.close();
    await expectLater(open(), throwsA(isA<Exception>()));
    expect(await readEnvelope(), payload.envelope);
  });

  test(
      'concurrent encrypted draft writes and repository CRUD remain persistent',
      () async {
    final db = await open();
    final repo = ProjectsRepository(database: db);
    await Future.wait(List.generate(
        20, (i) => db.saveDraft('synthetic-$i', {'value': 'Synthetic $i'})));
    final id = await repo.createProject('New synthetic project', null);
    await repo.createFormField(
        projectId: id, label: 'Synthetic field', fieldType: 'text', order: 1);
    final field = (await repo.getFormFields(id)).single;
    final entry = await repo.createNewPatientEntry(id);
    await repo.saveFieldValue(
        entryId: entry,
        fieldId: field.fieldId,
        textValue: 'Synthetic saved value');
    expect((await repo.getProjectEntries(id)).single.fieldValues.single.value,
        'Synthetic saved value');
    expect((await repo.getProject(id))!.entryCount, 1);
    final state = db.snapshot();
    await db.close();
    opened = null;
    final reopened = await open();
    expect(reopened.snapshot(), state);
    for (var i = 0; i < 20; i++) {
      expect(
          await reopened.readDraft('synthetic-$i'), {'value': 'Synthetic $i'});
    }
    await ProjectsRepository(database: reopened).deletePatientEntry(entry);
    expect(
        (await ProjectsRepository(database: reopened).getProject(id))!
            .entryCount,
        0);
  });

  test(
      'fresh encryption uses a unique nonce and rejects envelope version changes',
      () async {
    final cipher = await DataCipher.load(secrets, encryptedFileExists: false);
    final first = await cipher.seal({'synthetic': 'value'});
    final second = await cipher.seal({'synthetic': 'value'});
    expect(jsonDecode(first)['nonce'], isNot(jsonDecode(second)['nonce']));
    expect(await cipher.open(first), {'synthetic': 'value'});
    final invalid = jsonDecode(first)..['version'] = 2;
    await expectLater(cipher.open(jsonEncode(invalid)), throwsStateError);
  });
}
