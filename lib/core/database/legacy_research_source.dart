import 'dart:convert';
import 'dart:io';
import 'package:cryptography/cryptography.dart';
import 'package:isar/isar.dart';
import '../../features/projects/data/models/project_model.dart';
import '../../features/projects/data/models/form_field_model.dart';
import '../../features/projects/data/models/patient_entry_model.dart';
import '../../features/projects/data/models/field_value_model.dart';
import '../storage/storage_adapters.dart';
import 'research_snapshot.dart';

class LegacyResearchSource {
  LegacyResearchSource(this.directory, this.preferences);
  final String directory;
  final LegacyPreferences preferences;
  static final schemas = [
    ProjectModelSchema,
    FormFieldModelSchema,
    PatientEntryModelSchema,
    FieldValueModelSchema
  ];
  Future<Isar> _open() => Isar.open(schemas,
      directory: directory, inspector: false, relaxedDurability: false);
  Future<bool> get exists =>
      File('$directory/${Isar.defaultName}.isar').exists();
  static Future<String> digest(String value) async =>
      base64Encode((await Sha256().hash(utf8.encode(value))).bytes);

  Future<Map<String, dynamic>?> readDatabase() async {
    if (!await exists) return null;
    final db = await _open();
    try {
      return await db.txn(() async {
        final data = emptySnapshot();
        data['projects'] =
            (await db.projectModels.where().findAll()).map(projectRow).toList();
        data['fields'] =
            (await db.formFieldModels.where().findAll()).map(fieldRow).toList();
        data['values'] = (await db.fieldValueModels.where().findAll())
            .map(valueRow)
            .toList();
        final entries = await db.patientEntryModels.where().findAll();
        data['entries'] = <Map<String, dynamic>>[];
        for (final entry in entries) {
          await entry.fieldValuesLink.load();
          (data['entries'] as List).add(
              entryRow(entry, entry.fieldValuesLink.map((v) => v.id).toList()));
        }
        validateSnapshot(data);
        return data;
      });
    } finally {
      await db.close();
    }
  }

  Future<Map<String, String>> readDrafts() async {
    final drafts = <String, String>{};
    for (final key in (await preferences.keys())
        .where((key) => key.startsWith('draft_'))
        .toList()
      ..sort()) {
      final raw = await preferences.read(key);
      if (raw == null || jsonDecode(raw) is! Map<String, dynamic>) {
        throw StateError('Legacy draft cannot be migrated');
      }
      drafts[key] = raw;
    }
    return drafts;
  }

  Future<Map<String, dynamic>> snapshot() async {
    final original = await readDatabase();
    final drafts = await readDrafts();
    final databaseFingerprint =
        original == null ? null : await digest(jsonEncode(original));
    final data = original ?? emptySnapshot();
    data['drafts'] = {
      for (final item in drafts.entries)
        item.key.substring(6): jsonDecode(item.value)
    };
    data['migration'] = {
      // Hash the unmodified legacy database representation before adding drafts.
      'database': databaseFingerprint,
      'drafts': {
        for (final item in drafts.entries) item.key: await digest(item.value)
      },
    };
    return data;
  }

  /// Called only after reopening and authenticating the encrypted destination.
  Future<void> cleanup(Map<String, dynamic> marker) async {
    final original = await readDatabase();
    final drafts = await readDrafts();
    if (original != null &&
        await digest(jsonEncode(original)) != marker['database']) {
      throw StateError('Legacy database changed; both copies were retained');
    }
    final fingerprints = Map<String, dynamic>.from(marker['drafts'] as Map);
    for (final item in drafts.entries) {
      if (fingerprints[item.key] != await digest(item.value)) {
        throw StateError('Legacy draft changed; both copies were retained');
      }
    }
    if (original != null) {
      final db = await _open();
      if (!await db.close(deleteFromDisk: true) || await exists) {
        throw StateError('Legacy database cleanup not confirmed');
      }
    }
    for (final key in drafts.keys) {
      await preferences.remove(key);
    }
  }
}
