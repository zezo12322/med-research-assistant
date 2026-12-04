import 'package:isar/isar.dart';
import 'package:med_research_assistant/core/database/legacy_research_source.dart';
import 'package:med_research_assistant/features/projects/data/models/project_model.dart';
import 'package:med_research_assistant/features/projects/data/models/form_field_model.dart';
import 'package:med_research_assistant/features/projects/data/models/patient_entry_model.dart';
import 'package:med_research_assistant/features/projects/data/models/field_value_model.dart';

const syntheticMarker = 'SYNTHETIC_PATIENT_ALPHA_7391';

Future<void> seedLegacyDatabase(String directory) async {
  final db = await Isar.open(LegacyResearchSource.schemas,
      directory: directory, inspector: false, relaxedDurability: false);
  try {
    await db.writeTxn(() async {
      final project = ProjectModel()
        ..id = 51
        ..projectId = 'project-alpha'
        ..name = syntheticMarker
        ..description = 'وصف تجريبي'
        ..createdAt = DateTime.utc(2025, 1, 2)
        ..updatedAt = DateTime.utc(2025, 2, 3)
        ..entryCount = 1;
      final archived = ProjectModel()
        ..id = 52
        ..projectId = 'project-archived'
        ..name = 'Archived synthetic study'
        ..createdAt = DateTime.utc(2025, 1, 1)
        ..isArchived = true;
      await db.projectModels.putAll([project, archived]);
      final values = <FieldValueModel>[];
      final types = FieldType.all;
      final text = [
        syntheticMarker,
        '-3.5',
        '2025-03-04T00:00:00.000Z',
        'AB+',
        'false',
        null
      ];
      for (var i = 0; i < types.length; i++) {
        await db.formFieldModels.put(FormFieldModel()
          ..id = 100 + i
          ..fieldId = 'field-$i'
          ..projectId = project.projectId
          ..label = 'حقل تجريبي $i'
          ..fieldType = types[i]
          ..dropdownOptions = (i == 3 ? 'A+, AB+, O-' : null)
          ..order = types.length - i
          ..isRequired = (i % 2 == 0)
          ..hint = (i == 1 ? 'Synthetic hint' : null)
          ..createdAt = DateTime.utc(2025, 1, 2));
        values.add(FieldValueModel()
          ..id = 300 + i
          ..entryId = 'entry-alpha'
          ..fieldId = 'field-$i'
          ..textValue = text[i]
          ..imagePath = (i == 5 ? '/synthetic/image-reference.png' : null)
          ..createdAt = DateTime.utc(2025, 3, 4)
          ..updatedAt = (i == 0 ? DateTime.utc(2025, 4, 1) : null));
      }
      await db.fieldValueModels.putAll(values);
      // Keep an orphan too: migration must not silently discard historic rows.
      await db.fieldValueModels.put(FieldValueModel()
        ..id = 999
        ..entryId = 'deleted-entry'
        ..fieldId = 'historic-field'
        ..textValue = 'Synthetic orphan value'
        ..createdAt = DateTime.utc(2024));
      final entry = PatientEntryModel()
        ..id = 201
        ..entryId = 'entry-alpha'
        ..projectId = project.projectId
        ..createdAt = DateTime.utc(2025, 3, 4)
        ..updatedAt = DateTime.utc(2025, 4, 1);
      await db.patientEntryModels.put(entry);
      entry.fieldValuesLink.addAll(values);
      await entry.fieldValuesLink.save();
    });
  } finally {
    await db.close();
  }
}
