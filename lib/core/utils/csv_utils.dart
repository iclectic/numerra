import 'package:csv/csv.dart';
import '../models/models.dart';
import 'number_parser.dart';

class CsvUtils {
  CsvUtils._();

  /// Export a ledger to CSV string.
  static String exportToCsv(Ledger ledger) {
    final columns = ledger.sortedColumns;
    final headers = columns.map((c) => c.name).toList();
    final rows = ledger.rows.map((row) {
      return columns.map((col) {
        final value = row.cellValues[col.id];
        if (value == null) return '';
        return value.toString();
      }).toList();
    }).toList();

    return CsvCodec().encoder.convert([headers, ...rows]);
  }

  /// Import CSV string and infer column types.
  static ImportResult importFromCsv(String csvString) {
    final rows = CsvCodec().decoder.convert(csvString);
    if (rows.isEmpty) {
      return ImportResult(headers: [], rows: [], inferredTypes: []);
    }

    final headers = rows.first.map((e) => e.toString()).toList();
    final dataRows = rows.skip(1).toList();

    // Infer types from data
    final inferredTypes = List<ColumnType>.filled(headers.length, ColumnType.text);
    for (var colIdx = 0; colIdx < headers.length; colIdx++) {
      inferredTypes[colIdx] = _inferColumnType(
        dataRows.map((r) => colIdx < r.length ? r[colIdx]?.toString() ?? '' : '').toList(),
      );
    }

    final parsedRows = dataRows.map((row) {
      return List<String>.generate(
        headers.length,
        (i) => i < row.length ? row[i]?.toString() ?? '' : '',
      );
    }).toList();

    return ImportResult(
      headers: headers,
      rows: parsedRows,
      inferredTypes: inferredTypes,
    );
  }

  static ColumnType _inferColumnType(List<String> samples) {
    if (samples.isEmpty) return ColumnType.text;

    final nonEmpty = samples.where((s) => s.trim().isNotEmpty).toList();
    if (nonEmpty.isEmpty) return ColumnType.text;

    // Check date
    int dateCount = 0;
    int numCount = 0;
    int currencyCount = 0;

    for (final s in nonEmpty) {
      if (NumberParser.tryParseDate(s) != null) dateCount++;
      if (NumberParser.tryParseDouble(s) != null) numCount++;
      if (RegExp(r'^[\$£€¥₹]').hasMatch(s.trim()) ||
          RegExp(r'^\([\d,.]+\)$').hasMatch(s.trim())) {
        currencyCount++;
      }
    }

    final threshold = nonEmpty.length * 0.7;

    if (dateCount >= threshold) return ColumnType.date;
    if (currencyCount >= threshold) return ColumnType.currency;
    if (numCount >= threshold) return ColumnType.number;

    // Check if categorical (few unique values)
    final unique = nonEmpty.toSet();
    if (unique.length <= nonEmpty.length * 0.3 && unique.length <= 20) {
      return ColumnType.category;
    }

    return ColumnType.text;
  }
}

class ImportResult {
  final List<String> headers;
  final List<List<String>> rows;
  final List<ColumnType> inferredTypes;

  const ImportResult({
    required this.headers,
    required this.rows,
    required this.inferredTypes,
  });
}
