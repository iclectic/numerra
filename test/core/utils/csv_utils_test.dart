import 'package:flutter_test/flutter_test.dart';
import 'package:ledger_grith/core/models/models.dart';
import 'package:ledger_grith/core/utils/csv_utils.dart';

void main() {
  group('CsvUtils.exportToCsv', () {
    test('exports ledger with headers and rows', () {
      final now = DateTime.now();
      final ledger = Ledger(
        id: 'l1',
        name: 'Test',
        createdAt: now,
        updatedAt: now,
        columns: [
          const ColumnDefinition(
              id: 'c1', name: 'Date', type: ColumnType.date, sortOrder: 0),
          const ColumnDefinition(
              id: 'c2', name: 'Amount', type: ColumnType.currency, sortOrder: 1),
        ],
        rows: [
          RowData(
            id: 'r1',
            ledgerId: 'l1',
            cellValues: {'c1': '2024-01-01', 'c2': -4.5},
            createdAt: now,
            updatedAt: now,
          ),
          RowData(
            id: 'r2',
            ledgerId: 'l1',
            cellValues: {'c1': '2024-01-02', 'c2': -10.0},
            createdAt: now,
            updatedAt: now,
          ),
        ],
      );

      final csv = CsvUtils.exportToCsv(ledger);
      final lines = csv.split('\r\n');
      expect(lines[0], 'Date,Amount');
      expect(lines[1], '2024-01-01,-4.5');
      expect(lines[2], '2024-01-02,-10.0');
    });

    test('exports empty ledger', () {
      final now = DateTime.now();
      final ledger = Ledger(
        id: 'l1',
        name: 'Empty',
        createdAt: now,
        updatedAt: now,
        columns: [
          const ColumnDefinition(
              id: 'c1', name: 'Name', type: ColumnType.text, sortOrder: 0),
        ],
        rows: [],
      );

      final csv = CsvUtils.exportToCsv(ledger);
      expect(csv.trim(), 'Name');
    });
  });

  group('CsvUtils.importFromCsv', () {
    test('parses CSV with headers and data', () {
      const csv = 'Date,Description,Amount\n2024-01-01,Coffee,-4.50\n2024-01-02,Bus,-2.00';
      final result = CsvUtils.importFromCsv(csv);

      expect(result.headers, ['Date', 'Description', 'Amount']);
      expect(result.rows.length, 2);
      expect(result.rows[0][0], '2024-01-01');
      expect(result.rows[0][1], 'Coffee');
      expect(result.rows[0][2], '-4.50');
    });

    test('infers column types', () {
      const csv = 'Date,Category,Amount\n'
          '2024-01-01,Food,-10\n'
          '2024-01-02,Food,-20\n'
          '2024-01-03,Transport,-5\n'
          '2024-01-04,Food,-15\n'
          '2024-01-05,Transport,-8';
      final result = CsvUtils.importFromCsv(csv);

      expect(result.inferredTypes[0], ColumnType.date);
      // Category has few unique values relative to count
      expect(result.inferredTypes[1], ColumnType.category);
      expect(result.inferredTypes[2], ColumnType.number);
    });

    test('handles empty CSV', () {
      final result = CsvUtils.importFromCsv('');
      expect(result.headers, isEmpty);
      expect(result.rows, isEmpty);
    });

    test('handles CSV with only headers', () {
      final result = CsvUtils.importFromCsv('A,B,C\n');
      expect(result.headers, ['A', 'B', 'C']);
      expect(result.rows, isEmpty);
    });
  });
}
