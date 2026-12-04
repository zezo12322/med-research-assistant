import 'package:uuid/uuid.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/database/encrypted_database.dart';
import '../../../../core/database/research_snapshot.dart';
import '../models/project_model.dart';
import '../models/form_field_model.dart';
import '../models/patient_entry_model.dart';
import '../models/field_value_model.dart';

/// Keeps the public app API while persisting only encrypted snapshots in Isar.
class ProjectsRepository {
  ProjectsRepository({EncryptedDatabase? database})
      : _db = database ?? IsarService.instance;
  final EncryptedDatabase _db;
  final _uuid = const Uuid();
  Future<Map<String, dynamic>?> readDraft(String projectId) =>
      _db.readDraft(projectId);
  Future<void> saveDraft(String projectId, Map<String, dynamic> draft) =>
      _db.saveDraft(projectId, draft);
  Future<void> deleteDraft(String projectId) => _db.deleteDraft(projectId);
  static List<Map<String, dynamic>> _table(
          Map<String, dynamic> state, String name) =>
      (state[name] as List).cast<Map<String, dynamic>>();
  static Map<String, dynamic>? _find(
          Map<String, dynamic> state, String table, String key, String id) =>
      _table(state, table).where((row) => row[key] == id).firstOrNull;
  static int _nextId(Map<String, dynamic> state, String table) =>
      _table(state, table).fold<int>(
          0, (max, row) => (row['id'] as int) > max ? row['id'] as int : max) +
      1;

  Future<String> createProject(String name, String? description) async {
    final id = _uuid.v4();
    await _db.transact<void>((state) {
      final model = ProjectModel()
        ..id = _nextId(state, 'projects')
        ..projectId = id
        ..name = name
        ..description = description
        ..createdAt = DateTime.now();
      (state['projects'] as List).add(projectRow(model));
    });
    return id;
  }

  Stream<List<ProjectModel>> watchAllProjects() => _db.watch().map((state) {
        final projects = rows(state, 'projects')
            .map(projectModel)
            .where((p) => !p.isArchived)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return projects;
      });
  Stream<ProjectModel?> watchProject(String id) => _db.watch().map((state) {
        final row = _find(state, 'projects', 'projectId', id);
        return row == null ? null : projectModel(row);
      });
  Future<ProjectModel?> getProject(String id) async {
    final row = _find(_db.snapshot(), 'projects', 'projectId', id);
    return row == null ? null : projectModel(row);
  }

  Future<ProjectModel?> getProjectById(String id) => getProject(id);
  Future<void> updateProject(String id, String name, String? description) =>
      _db.transact<void>((state) {
        final row = _find(state, 'projects', 'projectId', id);
        if (row != null) {
          row['name'] = name;
          row['description'] = description;
          row['updatedAt'] = DateTime.now().toIso8601String();
        }
      });
  Future<void> deleteProject(String id) => _db.transact<void>((state) {
        final entries = _table(state, 'entries')
            .where((e) => e['projectId'] == id)
            .map((e) => e['entryId'])
            .toSet();
        final fields = _table(state, 'fields')
            .where((f) => f['projectId'] == id)
            .map((f) => f['fieldId'])
            .toSet();
        (state['values'] as List).removeWhere((v) =>
            entries.contains(v['entryId']) || fields.contains(v['fieldId']));
        (state['entries'] as List).removeWhere((e) => e['projectId'] == id);
        (state['fields'] as List).removeWhere((f) => f['projectId'] == id);
        (state['projects'] as List).removeWhere((p) => p['projectId'] == id);
        (state['drafts'] as Map).remove(id);
      });

  Future<void> createFormField(
          {required String projectId,
          required String label,
          required String fieldType,
          String? dropdownOptions,
          required int order,
          bool isRequired = false,
          String? hint}) =>
      _db.transact<void>((state) {
        final field = FormFieldModel()
          ..id = _nextId(state, 'fields')
          ..fieldId = _uuid.v4()
          ..projectId = projectId
          ..label = label
          ..fieldType = fieldType
          ..dropdownOptions = dropdownOptions
          ..order = order
          ..isRequired = isRequired
          ..hint = hint
          ..createdAt = DateTime.now();
        (state['fields'] as List).add(fieldRow(field));
      });
  Future<List<FormFieldModel>> getProjectFields(String id) async =>
      rows(_db.snapshot(), 'fields')
          .where((f) => f['projectId'] == id)
          .map(fieldModel)
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
  Future<List<FormFieldModel>> getFormFields(String id) => getProjectFields(id);
  Future<void> deleteFormField(String id) => _db.transact<void>((state) {
        // Preserve historic values when a form field is removed, as the old app did.
        (state['fields'] as List).removeWhere((f) => f['fieldId'] == id);
      });

  Future<String> createNewPatientEntry(String projectId) async {
    final entry = PatientEntryModel()
      ..entryId = _uuid.v4()
      ..projectId = projectId
      ..createdAt = DateTime.now();
    await createPatientEntry(entry);
    return entry.entryId;
  }

  Future<void> createPatientEntry(PatientEntryModel entry) =>
      _db.transact<void>((state) {
        if (_find(state, 'entries', 'entryId', entry.entryId) != null) {
          throw StateError('Entry already exists');
        }
        entry.id = _nextId(state, 'entries');
        (state['entries'] as List)
            .add(entryRow(entry, entry.fieldValues.map((v) => v.id).toList()));
        final project = _find(state, 'projects', 'projectId', entry.projectId);
        if (project != null) {
          project['entryCount'] = (project['entryCount'] as int) + 1;
        }
      });
  Future<List<PatientEntryModel>> getProjectEntries(String id) async {
    final state = _db.snapshot();
    return rows(state, 'entries')
        .where((e) => e['projectId'] == id)
        .map((e) => entryModel(e, rows(state, 'values')))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> updatePatientEntry(PatientEntryModel entry) =>
      _db.transact<void>((state) {
        final row = _find(state, 'entries', 'entryId', entry.entryId);
        if (row != null) {
          row['updatedAt'] = DateTime.now().toIso8601String();
          row['links'] = entry.fieldValues.map((v) => v.id).toList();
        }
      });
  Future<void> deletePatientEntry(String id) => _db.transact<void>((state) {
        final entry = _find(state, 'entries', 'entryId', id);
        if (entry == null) return;
        final project =
            _find(state, 'projects', 'projectId', entry['projectId'] as String);
        if (project != null && (project['entryCount'] as int) > 0) {
          project['entryCount'] = (project['entryCount'] as int) - 1;
        }
        (state['values'] as List).removeWhere((v) => v['entryId'] == id);
        (state['entries'] as List).removeWhere((e) => e['entryId'] == id);
      });

  Future<void> saveFieldValue(
          {required String entryId,
          required String fieldId,
          String? textValue,
          String? imagePath}) =>
      _db.transact<void>((state) {
        final existing = _table(state, 'values')
            .where((v) => v['entryId'] == entryId && v['fieldId'] == fieldId)
            .firstOrNull;
        if (existing != null) {
          existing['textValue'] = textValue;
          existing['imagePath'] = imagePath;
          existing['updatedAt'] = DateTime.now().toIso8601String();
        } else {
          final value = FieldValueModel()
            ..id = _nextId(state, 'values')
            ..entryId = entryId
            ..fieldId = fieldId
            ..textValue = textValue
            ..imagePath = imagePath
            ..createdAt = DateTime.now();
          (state['values'] as List).add(valueRow(value));
          final entry = _find(state, 'entries', 'entryId', entryId);
          if (entry != null) (entry['links'] as List).add(value.id);
        }
      });
  Future<Map<String, FieldValueModel>> getEntryValues(String id) async {
    final values = rows(_db.snapshot(), 'values')
        .where((v) => v['entryId'] == id)
        .map(valueModel);
    return {for (final value in values) value.fieldId: value};
  }

  Future<void> deleteAllData() => _db.transact<void>((state) {
        state.addAll(emptySnapshot());
      });
}
