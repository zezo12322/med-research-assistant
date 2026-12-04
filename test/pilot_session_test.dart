import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:med_research_assistant/core/database/encrypted_database.dart';
import 'package:med_research_assistant/core/database/legacy_research_source.dart';
import 'package:med_research_assistant/core/storage/credential_store.dart';
import 'package:med_research_assistant/core/storage/data_cipher.dart';
import 'package:med_research_assistant/core/storage/scoped_storage.dart';
import 'package:med_research_assistant/features/pilot/pilot_session.dart';
import 'helpers/memory_storage.dart';

void main() {
  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
  });
  test('pilot seeds once and keeps normal app data, keys and PIN untouched',
      () async {
    final directory = await Directory.systemTemp.createTemp('research-pilot-');
    final secrets = MemorySecrets();
    final preferences = MemoryPreferences();
    EncryptedDatabase? production;
    PilotSession? pilot;
    try {
      final credentials = CredentialStore(secrets, preferences);
      await credentials.savePin('9999');
      production = await EncryptedDatabase.open(
          directory: directory.path,
          secrets: secrets,
          legacy: LegacyResearchSource(directory.path, preferences));
      await production
          .saveDraft('normal-app', {'synthetic': 'normal app draft'});
      final original = production.snapshot();
      final key = secrets.values[DataCipher.keyName];
      await production.close();
      production = null;
      pilot = await PilotSession.open(directory, secrets);
      final projects = await pilot.repository.watchAllProjects().first;
      expect(projects.single.name, startsWith('SYNTHETIC'));
      final entries =
          await pilot.repository.getProjectEntries(projects.single.projectId);
      expect(entries.length, 3);
      expect(entries.map((e) => e.entryId.substring(0, 8)).toSet().length, 3);
      expect(await pilot.credentials.readPin(), '2468');
      expect(secrets.values[DataCipher.keyName], key);
      expect(await credentials.readPin(), '9999');
      await pilot.repository.saveDraft('pilot-only', {'invented': 'draft'});
      await pilot.repository.updateProject(
          projects.single.projectId, 'Edited synthetic study', null);
      await pilot.database.close();
      pilot = null;
      pilot = await PilotSession.open(directory, secrets);
      expect((await pilot.repository.watchAllProjects().first).single.name,
          'Edited synthetic study');
      expect(await pilot.repository.readDraft('pilot-only'),
          {'invented': 'draft'});
      await pilot.database.close();
      pilot = null;
      production = await EncryptedDatabase.open(
          directory: directory.path,
          secrets: secrets,
          legacy: LegacyResearchSource(directory.path, preferences));
      expect(production.snapshot(), original);
    } finally {
      await pilot?.database.close();
      await production?.close();
      await directory.delete(recursive: true);
    }
  });

  test('scoped adapters expose only their own namespace', () async {
    final secrets = MemorySecrets()..values['normal'] = 'kept';
    final scoped = ScopedSecretStore(secrets, 'evaluation.');
    await scoped.write('normal', 'synthetic');
    expect(await scoped.read('normal'), 'synthetic');
    expect(secrets.values['normal'], 'kept');
    await scoped.delete('normal');
    expect(secrets.values, {'normal': 'kept'});
    final old = MemoryPreferences(
        {'draft_real': 'kept', 'evaluation.draft_demo': 'synthetic'});
    final legacy = ScopedLegacyPreferences(old, 'evaluation.');
    expect(await legacy.keys(), {'draft_demo'});
    await legacy.remove('draft_demo');
    expect(old.values, {'draft_real': 'kept'});
  });
}
