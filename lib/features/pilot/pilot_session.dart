import 'dart:io';
import '../../core/database/encrypted_database.dart';
import '../../core/database/legacy_research_source.dart';
import '../../core/database/research_snapshot.dart';
import '../../core/storage/credential_store.dart';
import '../../core/storage/scoped_storage.dart';
import '../../core/storage/storage_adapters.dart';
import '../projects/data/models/project_model.dart';
import '../projects/data/models/form_field_model.dart';
import '../projects/data/models/patient_entry_model.dart';
import '../projects/data/models/field_value_model.dart';
import '../projects/data/repositories/projects_repository.dart';

class PilotSession {
  PilotSession._(this.database, this.credentials);
  final EncryptedDatabase database;
  final CredentialStore credentials;
  ProjectsRepository get repository => ProjectsRepository(database: database);
  static const initialPin =
      '2468'; // Public synthetic-demo credential, not a real user PIN.
  static const folderName = 'synthetic_pilot_v1';

  static Future<PilotSession> open(
      Directory applicationDirectory, SecretStore platformSecrets) async {
    final directory = Directory('${applicationDirectory.path}/$folderName');
    await directory.create(recursive: true);
    final secrets =
        ScopedSecretStore(platformSecrets, 'research.synthetic-pilot.v1.');
    const preferences = EmptyLegacyPreferences();
    final credentials = CredentialStore(secrets, preferences);
    final database = await EncryptedDatabase.open(
        directory: directory.path,
        secrets: secrets,
        legacy: LegacyResearchSource(directory.path, preferences));
    try {
      if (!await credentials.hasPin()) await credentials.savePin(initialPin);
      await _seed(database);
      return PilotSession._(database, credentials);
    } catch (_) {
      await database.close();
      rethrow;
    }
  }

  static Future<void> _seed(EncryptedDatabase database) async {
    final current = database.snapshot();
    if (current['pilotSeedVersion'] == 1 ||
        (current['projects'] as List).isNotEmpty) {
      return;
    }
    await database.transact<void>((state) {
      // Seed once, atomically. Never replace an existing pilot user's edits.
      if (state['pilotSeedVersion'] == 1 ||
          (state['projects'] as List).isNotEmpty) {
        return;
      }
      const projectId = 'synthetic-pilot-project';
      final date = DateTime.utc(2026, 1, 15);
      final project = ProjectModel()
        ..id = 1
        ..projectId = projectId
        ..name = 'SYNTHETIC — Example study'
        ..description =
            'Invented records for usability testing only. Do not enter patient information.'
        ..createdAt = date
        ..entryCount = 3;
      (state['projects'] as List).add(projectRow(project));
      const labels = [
        'Synthetic participant code',
        'Example score',
        'Example visit date',
        'Example group',
        'Example flag',
        'Optional synthetic image'
      ];
      final types = FieldType.all;
      for (var index = 0; index < types.length; index++) {
        final field = FormFieldModel()
          ..id = index + 1
          ..fieldId = 'synthetic-field-$index'
          ..projectId = projectId
          ..label = labels[index]
          ..fieldType = types[index]
          ..order = index
          ..dropdownOptions =
              (types[index] == FieldType.dropdown ? 'Group A,Group B' : null)
          ..isRequired = index == 0
          ..createdAt = date;
        (state['fields'] as List).add(fieldRow(field));
      }
      for (var index = 0; index < 3; index++) {
        final serial = (index + 1).toString().padLeft(8, '0');
        final entry = PatientEntryModel()
          ..id = index + 1
          ..entryId = '$serial-1111-4111-8111-111111111111'
          ..projectId = projectId
          ..createdAt = date.add(Duration(days: index));
        final values = [
          'DEMO-00${index + 1}',
          '${10 + index}',
          date.add(Duration(days: index)).toIso8601String(),
          index.isEven ? 'Group A' : 'Group B',
          index.isEven ? 'true' : 'false',
          ''
        ];
        final links = <int>[];
        for (var field = 0; field < types.length; field++) {
          if (types[field] == FieldType.image) continue;
          final value = FieldValueModel()
            ..id = index * types.length + field + 1
            ..entryId = entry.entryId
            ..fieldId = 'synthetic-field-$field'
            ..textValue = values[field]
            ..createdAt = entry.createdAt;
          (state['values'] as List).add(valueRow(value));
          links.add(value.id);
        }
        (state['entries'] as List).add(entryRow(entry, links));
      }
      state['pilotSeedVersion'] = 1;
    });
  }
}
