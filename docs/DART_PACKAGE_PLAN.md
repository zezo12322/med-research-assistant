# Proposed Dart export package

Status: proposal and tested internal boundary; **not published**. The working name `research_form_csv` has not been checked for availability on pub.dev.

## Evidence in this repository

- `FormFieldModel` stores a field ID, label, string field type, order, required flag and comma-separated dropdown options, with Isar annotations.
- `FieldValueModel` exposes text or an image path as a string.
- Both `lib/features/export/presentation/screens/export_screen.dart` and `lib/features/projects/presentation/screens/export_screen.dart` assemble CSV rows, format dates and replace image paths with a marker.
- This branch introduces plugin-free `lib/features/export/services/csv_export_utils.dart` and uses it in both screens. Its tests exercise formula protection, signed numeric values, dates, images, CSV escaping and file names.

These are actual implementation boundaries. A general medical-data SDK, encryption library or complete form-builder package is not justified by the present code.

## First useful scope

A pure Dart package accepting immutable field descriptors and entry value maps keyed by field ID, returning CSV text or rows. Keep Isar loading, Flutter widgets, file paths, device permissions and sharing in adapters inside the app.

Preserve the existing six field types, stable field ordering, empty values for missing/new optional fields, date-only formatting and image markers. Keep spreadsheet-safe mode explicit, documented and enabled by default; provide a clearly named raw mode only after assessing the scientific-data use case. Never imply that formula protection anonymises records.

The current short entry IDs and local timestamps need an explicit compatibility decision before extraction: retain a legacy app adapter while offering full IDs and a documented timestamp format in the new API. Do not silently change existing exports.

## Proposed API shape

```dart
final csv = exporter.encode(
  fields: fields,
  entries: entries,
  spreadsheetSafe: true,
);
```

This is a design sketch, not an API that already exists. Field and entry DTO names should be agreed through a real consumer example.

## Staged work and acceptance

1. **Characterise current output.** Synthetic golden tests for each field type, missing values, reordered fields, Arabic, quotes, commas, newlines and formula prefixes; cover headers as well as data.
2. **Separate row assembly.** Add pure descriptors and row generation internally, using the existing csv dependency. Compare old and new output with synthetic projects before switching the active screen.
3. **Try a second consumer.** A standalone Dart command-line example reads a synthetic form and prints CSV without Flutter or native plugins. Obtain feedback from an independent user; do not invent downstream adoption.
4. **Create a package directory.** Add its own pubspec, MIT licence, README, CHANGELOG, example and pure Dart tests. Test supported SDK bounds, deterministic output, malformed inputs and performance on a defined synthetic dataset.
5. **Verify publishability.** Run `dart analyze`, `dart test` and `dart pub publish --dry-run`; inspect the archive for medical data, local paths and credentials. Confirm the name, ownership, licence notices and maintainer capacity.
6. **Publish deliberately.** Publishing to pub.dev and migrating app dependencies require a separate release decision after the checks pass. This task does not publish a package.

## Out of scope

Authentication, database encryption, biometric plugins, UI widgets, consent management, clinical validation, cloud services and patient datasets. Do not extract the legacy PIN encryption into a reusable package.

## Measures of usefulness

Record real issue reports, independent integrations, tested platform/SDK versions and repeat use. Package downloads alone do not establish unique users; stars and bot PRs do not establish external code contributions. No adoption or programme qualification target is guaranteed.
