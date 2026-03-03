import 'package:flutter_test/flutter_test.dart';
import 'package:ledger_grith/core/engine/computation_engine.dart';
import 'package:ledger_grith/core/models/models.dart';

void main() {
  final dateCol = ColumnDefinition(
    id: 'col_date',
    name: 'Date',
    type: ColumnType.date,
    sortOrder: 0,
  );
  final descCol = ColumnDefinition(
    id: 'col_desc',
    name: 'Description',
    type: ColumnType.text,
    sortOrder: 1,
  );
  final catCol = ColumnDefinition(
    id: 'col_cat',
    name: 'Category',
    type: ColumnType.category,
    sortOrder: 2,
  );
  final amtCol = ColumnDefinition(
    id: 'col_amt',
    name: 'Amount',
    type: ColumnType.currency,
    sortOrder: 3,
  );

  final columns = [dateCol, descCol, catCol, amtCol];

  RowData makeRow(String id, String date, String desc, String cat, double amt) {
    final now = DateTime.now();
    return RowData(
      id: id,
      ledgerId: 'ledger1',
      cellValues: {
        'col_date': date,
        'col_desc': desc,
        'col_cat': cat,
        'col_amt': amt,
      },
      createdAt: now,
      updatedAt: now,
    );
  }

  group('ComputationEngine.compute', () {
    test('computes column totals for numeric columns', () {
      final rows = [
        makeRow('r1', '2024-01-01', 'Coffee', 'Food', -4.50),
        makeRow('r2', '2024-01-02', 'Bus', 'Transport', -2.00),
        makeRow('r3', '2024-01-03', 'Salary', 'Income', 3000.00),
      ];

      final result = ComputationEngine.compute(
        columns: columns,
        rows: rows,
        amountColumnId: 'col_amt',
        dateColumnId: 'col_date',
        categoryColumnId: 'col_cat',
      );

      expect(result.columnTotals['col_amt'], closeTo(2993.50, 0.01));
    });

    test('computes row totals', () {
      final rows = [
        makeRow('r1', '2024-01-01', 'Coffee', 'Food', -4.50),
        makeRow('r2', '2024-01-02', 'Bus', 'Transport', -2.00),
      ];

      final result = ComputationEngine.compute(
        columns: columns,
        rows: rows,
        amountColumnId: 'col_amt',
        dateColumnId: 'col_date',
        categoryColumnId: 'col_cat',
        computeRowTotals: true,
      );

      expect(result.rowTotals['r1'], closeTo(-4.50, 0.01));
      expect(result.rowTotals['r2'], closeTo(-2.00, 0.01));
    });

    test('computes cumulative over time sorted by date', () {
      final rows = [
        makeRow('r3', '2024-01-03', 'Lunch', 'Food', -10.00),
        makeRow('r1', '2024-01-01', 'Coffee', 'Food', -4.50),
        makeRow('r2', '2024-01-02', 'Bus', 'Transport', -2.00),
      ];

      final result = ComputationEngine.compute(
        columns: columns,
        rows: rows,
        amountColumnId: 'col_amt',
        dateColumnId: 'col_date',
        categoryColumnId: 'col_cat',
      );

      expect(result.cumulativeOverTime.length, 3);
      // Should be sorted by date
      expect(result.cumulativeOverTime[0].rowId, 'r1');
      expect(result.cumulativeOverTime[0].cumulativeValue, closeTo(-4.50, 0.01));
      expect(result.cumulativeOverTime[1].rowId, 'r2');
      expect(result.cumulativeOverTime[1].cumulativeValue, closeTo(-6.50, 0.01));
      expect(result.cumulativeOverTime[2].rowId, 'r3');
      expect(result.cumulativeOverTime[2].cumulativeValue, closeTo(-16.50, 0.01));
    });

    test('computes category totals', () {
      final rows = [
        makeRow('r1', '2024-01-01', 'Coffee', 'Food', -4.50),
        makeRow('r2', '2024-01-02', 'Bus', 'Transport', -2.00),
        makeRow('r3', '2024-01-03', 'Lunch', 'Food', -12.00),
        makeRow('r4', '2024-01-04', 'Taxi', 'Transport', -15.00),
      ];

      final result = ComputationEngine.compute(
        columns: columns,
        rows: rows,
        amountColumnId: 'col_amt',
        dateColumnId: 'col_date',
        categoryColumnId: 'col_cat',
      );

      expect(result.categoryTotals['Food'], closeTo(-16.50, 0.01));
      expect(result.categoryTotals['Transport'], closeTo(-17.00, 0.01));
    });

    test('handles empty rows', () {
      final result = ComputationEngine.compute(
        columns: columns,
        rows: [],
        amountColumnId: 'col_amt',
        dateColumnId: 'col_date',
        categoryColumnId: 'col_cat',
      );

      expect(result.columnTotals['col_amt'], 0.0);
      expect(result.cumulativeOverTime, isEmpty);
      expect(result.categoryTotals, isEmpty);
    });

    test('handles rows with null amount', () {
      final now = DateTime.now();
      final rows = [
        RowData(
          id: 'r1',
          ledgerId: 'ledger1',
          cellValues: {
            'col_date': '2024-01-01',
            'col_desc': 'No amount',
            'col_cat': 'Food',
            // col_amt is missing
          },
          createdAt: now,
          updatedAt: now,
        ),
        makeRow('r2', '2024-01-02', 'Bus', 'Transport', -2.00),
      ];

      final result = ComputationEngine.compute(
        columns: columns,
        rows: rows,
        amountColumnId: 'col_amt',
        dateColumnId: 'col_date',
        categoryColumnId: 'col_cat',
      );

      expect(result.columnTotals['col_amt'], closeTo(-2.00, 0.01));
      // Only one entry in cumulative (the one with valid amount)
      expect(result.cumulativeOverTime.length, 1);
    });

    test('handles rows with no date — excluded from cumulative', () {
      final now = DateTime.now();
      final rows = [
        RowData(
          id: 'r1',
          ledgerId: 'ledger1',
          cellValues: {
            'col_desc': 'No date entry',
            'col_cat': 'Food',
            'col_amt': -5.0,
          },
          createdAt: now,
          updatedAt: now,
        ),
        makeRow('r2', '2024-01-02', 'Bus', 'Transport', -2.00),
      ];

      final result = ComputationEngine.compute(
        columns: columns,
        rows: rows,
        amountColumnId: 'col_amt',
        dateColumnId: 'col_date',
        categoryColumnId: 'col_cat',
      );

      // Column total includes both rows
      expect(result.columnTotals['col_amt'], closeTo(-7.00, 0.01));
      // Cumulative only includes row with date
      expect(result.cumulativeOverTime.length, 1);
      expect(result.cumulativeOverTime[0].rowId, 'r2');
    });

    test('applies date filter', () {
      final rows = [
        makeRow('r1', '2024-01-01', 'Old', 'Food', -100.00),
        makeRow('r2', '2024-06-15', 'Recent', 'Food', -20.00),
      ];

      final result = ComputationEngine.compute(
        columns: columns,
        rows: rows,
        amountColumnId: 'col_amt',
        dateColumnId: 'col_date',
        categoryColumnId: 'col_cat',
        filterStartDate: DateTime(2024, 6, 1),
      );

      // Only the recent row passes filter for cumulative
      expect(result.cumulativeOverTime.length, 1);
      expect(result.cumulativeOverTime[0].rowId, 'r2');
    });
  });

  group('ComputationEngine.updateColumnTotalForCell', () {
    test('incremental update adds difference', () {
      final totals = {'col_amt': 100.0};
      final updated = ComputationEngine.updateColumnTotalForCell(
        currentTotals: totals,
        columnId: 'col_amt',
        oldValue: 10.0,
        newValue: 25.0,
      );
      expect(updated['col_amt'], closeTo(115.0, 0.01));
    });

    test('handles null old value', () {
      final totals = {'col_amt': 50.0};
      final updated = ComputationEngine.updateColumnTotalForCell(
        currentTotals: totals,
        columnId: 'col_amt',
        oldValue: null,
        newValue: 10.0,
      );
      expect(updated['col_amt'], closeTo(60.0, 0.01));
    });

    test('handles null new value', () {
      final totals = {'col_amt': 50.0};
      final updated = ComputationEngine.updateColumnTotalForCell(
        currentTotals: totals,
        columnId: 'col_amt',
        oldValue: 20.0,
        newValue: null,
      );
      expect(updated['col_amt'], closeTo(30.0, 0.01));
    });
  });

  group('ComputationEngine.updateRowTotal', () {
    test('computes sum of numeric columns in a row', () {
      final numCol1 = ColumnDefinition(
        id: 'n1', name: 'Amount', type: ColumnType.currency, sortOrder: 0);
      final numCol2 = ColumnDefinition(
        id: 'n2', name: 'Tax', type: ColumnType.number, sortOrder: 1);
      final now = DateTime.now();

      final row = RowData(
        id: 'r1',
        ledgerId: 'l1',
        cellValues: {'n1': 100.0, 'n2': 8.5},
        createdAt: now,
        updatedAt: now,
      );

      final total = ComputationEngine.updateRowTotal(
        numericColumns: [numCol1, numCol2],
        row: row,
      );

      expect(total, closeTo(108.5, 0.01));
    });
  });
}
