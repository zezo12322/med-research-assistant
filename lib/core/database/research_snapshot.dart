import '../../features/projects/data/models/project_model.dart';
import '../../features/projects/data/models/form_field_model.dart';
import '../../features/projects/data/models/patient_entry_model.dart';
import '../../features/projects/data/models/field_value_model.dart';

Map<String, dynamic> emptySnapshot() => {
      'schema': 1,
      'projects': <dynamic>[],
      'fields': <dynamic>[],
      'entries': <dynamic>[],
      'values': <dynamic>[],
      'drafts': <String, dynamic>{}
    };

List<Map<String, dynamic>> rows(Map<String, dynamic> data, String table) =>
    (data[table] as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();

Map<String, dynamic> projectRow(ProjectModel p) => {
      'id': p.id,
      'projectId': p.projectId,
      'name': p.name,
      'description': p.description,
      'createdAt': p.createdAt.toIso8601String(),
      'updatedAt': p.updatedAt?.toIso8601String(),
      'entryCount': p.entryCount,
      'isArchived': p.isArchived
    };
ProjectModel projectModel(Map<String, dynamic> p) => ProjectModel()
  ..id = p['id'] as int
  ..projectId = p['projectId'] as String
  ..name = p['name'] as String
  ..description = p['description'] as String?
  ..createdAt = DateTime.parse(p['createdAt'] as String)
  ..updatedAt =
      p['updatedAt'] == null ? null : DateTime.parse(p['updatedAt'] as String)
  ..entryCount = p['entryCount'] as int
  ..isArchived = p['isArchived'] as bool;

Map<String, dynamic> fieldRow(FormFieldModel f) => {
      'id': f.id,
      'fieldId': f.fieldId,
      'projectId': f.projectId,
      'label': f.label,
      'fieldType': f.fieldType,
      'dropdownOptions': f.dropdownOptions,
      'order': f.order,
      'isRequired': f.isRequired,
      'hint': f.hint,
      'createdAt': f.createdAt.toIso8601String()
    };
FormFieldModel fieldModel(Map<String, dynamic> f) => FormFieldModel()
  ..id = f['id'] as int
  ..fieldId = f['fieldId'] as String
  ..projectId = f['projectId'] as String
  ..label = f['label'] as String
  ..fieldType = f['fieldType'] as String
  ..dropdownOptions = f['dropdownOptions'] as String?
  ..order = f['order'] as int
  ..isRequired = f['isRequired'] as bool
  ..hint = f['hint'] as String?
  ..createdAt = DateTime.parse(f['createdAt'] as String);

Map<String, dynamic> valueRow(FieldValueModel v) => {
      'id': v.id,
      'entryId': v.entryId,
      'fieldId': v.fieldId,
      'textValue': v.textValue,
      'imagePath': v.imagePath,
      'createdAt': v.createdAt.toIso8601String(),
      'updatedAt': v.updatedAt?.toIso8601String()
    };
FieldValueModel valueModel(Map<String, dynamic> v) => FieldValueModel()
  ..id = v['id'] as int
  ..entryId = v['entryId'] as String
  ..fieldId = v['fieldId'] as String
  ..textValue = v['textValue'] as String?
  ..imagePath = v['imagePath'] as String?
  ..createdAt = DateTime.parse(v['createdAt'] as String)
  ..updatedAt =
      v['updatedAt'] == null ? null : DateTime.parse(v['updatedAt'] as String);

Map<String, dynamic> entryRow(PatientEntryModel e, List<int> links) => {
      'id': e.id,
      'entryId': e.entryId,
      'projectId': e.projectId,
      'createdAt': e.createdAt.toIso8601String(),
      'updatedAt': e.updatedAt?.toIso8601String(),
      'links': links
    };
PatientEntryModel entryModel(
    Map<String, dynamic> e, List<Map<String, dynamic>> values) {
  final links = (e['links'] as List).cast<int>();
  final related = values
      .where((v) => v['entryId'] == e['entryId'] || links.contains(v['id']))
      .map(valueModel)
      .toList();
  return PatientEntryModel()
    ..id = e['id'] as int
    ..entryId = e['entryId'] as String
    ..projectId = e['projectId'] as String
    ..createdAt = DateTime.parse(e['createdAt'] as String)
    ..updatedAt =
        e['updatedAt'] == null ? null : DateTime.parse(e['updatedAt'] as String)
    ..loadedFieldValues = related;
}

void validateSnapshot(Map<String, dynamic> data) {
  if (data['schema'] != 1) throw StateError('Unsupported research data schema');
  rows(data, 'projects').forEach(projectModel);
  rows(data, 'fields').forEach(fieldModel);
  final values = rows(data, 'values');
  values.forEach(valueModel);
  for (final entry in rows(data, 'entries')) {
    entryModel(entry, values);
  }
  final drafts = data['drafts'] as Map;
  for (final draft in drafts.values) {
    if (draft is! Map) throw StateError('Invalid draft data');
  }
}
