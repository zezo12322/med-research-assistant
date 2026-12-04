import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_research_assistant/features/export/services/csv_export_utils.dart';

void main() {
  group('spreadsheet text protection', () {
    for (final value in [
      '=1+1',
      '+SUM(1,2)',
      '-1+2',
      '@SUM(1,2)',
      '  =1+1',
      '\t=1+1',
      '\r=1+1',
      '\n=1+1',
    ]) {
      test('protects ${value.codeUnits}', () {
        expect(spreadsheetSafeCell(value), "'$value");
      });
    }

    test('keeps ordinary, empty, Arabic and quoted text intact', () {
      for (final value in ['', 'Synthetic example', 'مثال تجريبي', 'a,"b"']) {
        expect(spreadsheetSafeCell(value), value);
      }
    });

    test('protects headers and survives CSV escaping and parsing', () {
      final cells = ['=header', 'a,"b"\nsecond line', 'مثال تجريبي'];
      final protected = cells.map(spreadsheetSafeCell).toList();
      final csv = const ListToCsvConverter().convert([protected]);
      expect(
        const CsvToListConverter(shouldParseNumbers: false).convert(csv).single,
        protected,
      );
    });
  });

  group('existing field semantics', () {
    test('preserves numeric values, including signed statistical values', () {
      for (final value in ['-3.5', '+2', '0', '1e-3']) {
        expect(formatCsvField(value, 'number'), value);
      }
      expect(formatCsvField('-1+2', 'number'), "'-1+2");
      expect(formatCsvField('=1+1', 'number'), "'=1+1");
      expect(formatCsvField('-3.5', 'text'), "'-3.5");
    });

    test('formats valid dates and preserves invalid input as protected text',
        () {
      expect(formatCsvField('2026-12-04T12:30:00', 'date'), '2026-12-04');
      expect(formatCsvField('unknown', 'date'), 'unknown');
      expect(formatCsvField('=1+1', 'date'), "'=1+1");
    });

    test('exports an image marker without its local path', () {
      expect(formatCsvField('/synthetic/example.png', 'image'), '[Image]');
      expect(formatCsvField('', 'image'), '');
    });

    test('keeps empty and boolean values', () {
      expect(formatCsvField('', 'text'), '');
      expect(formatCsvField('true', 'boolean'), 'true');
      expect(formatCsvField('false', 'boolean'), 'false');
    });
  });

  group('export file names', () {
    test('removes separators, control characters and reserved punctuation', () {
      final name = csvExportFileName('../a\\b:c?d\n', 42);
      expect(name, isNot(contains('/')));
      expect(name, isNot(contains('\\')));
      expect(name, isNot(contains(':')));
      expect(name, isNot(contains('?')));
      expect(name, isNot(contains('\n')));
      expect(name, endsWith('_42.csv'));
    });

    test('preserves Arabic and uses a fallback for an empty name', () {
      expect(csvExportFileName('بحث تجريبي', 42), 'بحث_تجريبي_42.csv');
      expect(csvExportFileName('', 42), 'research_42.csv');
    });
  });
}
