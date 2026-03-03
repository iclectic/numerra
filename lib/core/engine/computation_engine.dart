import 'dart:collection';

import '../models/models.dart';
import '../utils/number_parser.dart';

/// Result of computation for a ledger.
class ComputationResult {
  /// Column totals: columnId -> total
  final Map<String, double> columnTotals;

  /// Row totals: rowId -> total of all numeric columns
  final Map<String, double> rowTotals;

  /// Cumulative amount over time: list of (date, cumulativeValue)
  final List<CumulativeEntry> cumulativeOverTime;

  /// Category totals: categoryValue -> total
  final Map<String, double> categoryTotals;

  const ComputationResult({
    this.columnTotals = const {},
    this.rowTotals = const {},
    this.cumulativeOverTime = const [],
    this.categoryTotals = const {},
  });
}

class CumulativeEntry {
  final DateTime date;
  final double cumulativeValue;
  final double value;
  final String rowId;

  const CumulativeEntry({
    required this.date,
    required this.cumulativeValue,
    required this.value,
    required this.rowId,
  });
}

/// Computation engine that processes ledger data efficiently.
/// Supports incremental updates when a single cell changes.
class ComputationEngine {
  ComputationEngine._();

  /// Full computation of a ledger.
  static ComputationResult compute({
    required List<ColumnDefinition> columns,
    required List<RowData> rows,
    String? amountColumnId,
    String? dateColumnId,
    String? categoryColumnId,
    bool computeRowTotals = false,
    DateTime? filterStartDate,
  }) {
    final numericCols = columns.where((c) => c.type.isNumeric).toList();

    // Column totals
    final columnTotals = <String, double>{};
    for (final col in numericCols) {
      columnTotals[col.id] = 0.0;
    }

    // Row totals
    final rowTotals = <String, double>{};

    for (final row in rows) {
      double rowTotal = 0.0;
      for (final col in numericCols) {
        final value = NumberParser.tryParseDouble(row.cellValues[col.id]);
        if (value != null) {
          columnTotals[col.id] = (columnTotals[col.id] ?? 0) + value;
          rowTotal += value;
        }
      }
      if (computeRowTotals) {
        rowTotals[row.id] = rowTotal;
      }
    }

    // Cumulative over time
    final cumulativeOverTime = _computeCumulative(
      rows: rows,
      amountColumnId: amountColumnId,
      dateColumnId: dateColumnId,
      filterStartDate: filterStartDate,
    );

    // Category totals
    final categoryTotals = _computeCategoryTotals(
      rows: rows,
      amountColumnId: amountColumnId,
      categoryColumnId: categoryColumnId,
      filterStartDate: filterStartDate,
      dateColumnId: dateColumnId,
    );

    return ComputationResult(
      columnTotals: columnTotals,
      rowTotals: rowTotals,
      cumulativeOverTime: cumulativeOverTime,
      categoryTotals: categoryTotals,
    );
  }

  /// Incrementally update column totals when a single cell changes.
  static Map<String, double> updateColumnTotalForCell({
    required Map<String, double> currentTotals,
    required String columnId,
    required dynamic oldValue,
    required dynamic newValue,
  }) {
    final result = Map<String, double>.from(currentTotals);
    final oldNum = NumberParser.tryParseDouble(oldValue) ?? 0.0;
    final newNum = NumberParser.tryParseDouble(newValue) ?? 0.0;
    result[columnId] = (result[columnId] ?? 0.0) - oldNum + newNum;
    return result;
  }

  /// Incrementally update row total when a cell in that row changes.
  static double updateRowTotal({
    required List<ColumnDefinition> numericColumns,
    required RowData row,
  }) {
    double total = 0.0;
    for (final col in numericColumns) {
      final value = NumberParser.tryParseDouble(row.cellValues[col.id]);
      if (value != null) total += value;
    }
    return total;
  }

  static List<CumulativeEntry> _computeCumulative({
    required List<RowData> rows,
    String? amountColumnId,
    String? dateColumnId,
    DateTime? filterStartDate,
  }) {
    if (amountColumnId == null || dateColumnId == null) return [];

    // Collect rows with valid date and amount
    final entries = <_SortableRow>[];
    for (final row in rows) {
      final date = NumberParser.tryParseDate(row.cellValues[dateColumnId]);
      final amount = NumberParser.tryParseDouble(row.cellValues[amountColumnId]);
      if (date != null && amount != null) {
        if (filterStartDate != null && date.isBefore(filterStartDate)) continue;
        entries.add(_SortableRow(date: date, amount: amount, rowId: row.id));
      }
    }

    // Sort by date ascending
    entries.sort((a, b) => a.date.compareTo(b.date));

    // Compute cumulative
    final result = <CumulativeEntry>[];
    double cumulative = 0.0;
    for (final entry in entries) {
      cumulative += entry.amount;
      result.add(CumulativeEntry(
        date: entry.date,
        cumulativeValue: cumulative,
        value: entry.amount,
        rowId: entry.rowId,
      ));
    }

    return result;
  }

  static Map<String, double> _computeCategoryTotals({
    required List<RowData> rows,
    String? amountColumnId,
    String? categoryColumnId,
    DateTime? filterStartDate,
    String? dateColumnId,
  }) {
    if (amountColumnId == null || categoryColumnId == null) return {};

    final totals = SplayTreeMap<String, double>();
    for (final row in rows) {
      // Apply date filter
      if (filterStartDate != null && dateColumnId != null) {
        final date = NumberParser.tryParseDate(row.cellValues[dateColumnId]);
        if (date != null && date.isBefore(filterStartDate)) continue;
      }

      final category = row.cellValues[categoryColumnId]?.toString() ?? '';
      if (category.isEmpty) continue;
      final amount = NumberParser.tryParseDouble(row.cellValues[amountColumnId]);
      if (amount != null) {
        totals[category] = (totals[category] ?? 0.0) + amount;
      }
    }

    return totals;
  }
}

class _SortableRow {
  final DateTime date;
  final double amount;
  final String rowId;

  const _SortableRow({
    required this.date,
    required this.amount,
    required this.rowId,
  });
}
