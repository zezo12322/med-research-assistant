/// Protects user-controlled text from being interpreted as a spreadsheet formula.
///
/// The apostrophe is part of the exported value. CSV quoting alone does not stop
/// formula evaluation. This is a spreadsheet safety measure, not de-identification.
String spreadsheetSafeCell(String value) {
  if (RegExp(r'^[\s\x00-\x20]*[=+\-@]').hasMatch(value) ||
      value.startsWith('\t') ||
      value.startsWith('\r') ||
      value.startsWith('\n')) {
    return "'$value";
  }
  return value;
}

/// Formats the field types already stored by the app without native plugins.
String formatCsvField(String value, String fieldType) {
  if (fieldType == 'image') return value.isEmpty ? '' : '[Image]';
  if (fieldType == 'date' && value.isNotEmpty) {
    final date = DateTime.tryParse(value);
    if (date != null) return date.toString().split(' ')[0];
  }
  if (fieldType == 'number') {
    // Preserve ordinary signed numbers used for statistical analysis. Everything
    // else, including spreadsheet expressions, goes through text protection.
    final number = num.tryParse(value);
    if (number != null && number.isFinite) return value;
  }
  return spreadsheetSafeCell(value);
}

/// Keeps a user-provided project name inside the chosen export directory.
String csvExportFileName(String projectName, int timestamp) {
  final name = projectName
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_')
      .replaceAll(' ', '_');
  return '${name.isEmpty ? 'research' : name}_$timestamp.csv';
}
