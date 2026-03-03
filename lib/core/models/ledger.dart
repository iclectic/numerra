import 'package:equatable/equatable.dart';
import 'column_definition.dart';
import 'column_type.dart';
import 'row_data.dart';

class Ledger extends Equatable {
  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ColumnDefinition> columns;
  final List<RowData> rows;
  final bool showRowTotals;

  const Ledger({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.columns = const [],
    this.rows = const [],
    this.showRowTotals = false,
  });

  Ledger copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<ColumnDefinition>? columns,
    List<RowData>? rows,
    bool? showRowTotals,
  }) {
    return Ledger(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      columns: columns ?? this.columns,
      rows: rows ?? this.rows,
      showRowTotals: showRowTotals ?? this.showRowTotals,
    );
  }

  List<ColumnDefinition> get sortedColumns {
    final sorted = List<ColumnDefinition>.from(columns);
    sorted.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return sorted;
  }

  List<ColumnDefinition> get numericColumns =>
      columns.where((c) => c.type.isNumeric).toList();

  ColumnDefinition? getColumnById(String columnId) {
    try {
      return columns.firstWhere((c) => c.id == columnId);
    } catch (_) {
      return null;
    }
  }

  ColumnDefinition? get dateColumn {
    try {
      return columns.firstWhere((c) => c.type == ColumnType.date);
    } catch (_) {
      return null;
    }
  }

  ColumnDefinition? get amountColumn {
    try {
      return columns.firstWhere(
        (c) => c.type == ColumnType.currency,
      );
    } catch (_) {
      return null;
    }
  }

  ColumnDefinition? get categoryColumn {
    try {
      return columns.firstWhere(
        (c) => c.type == ColumnType.category,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  List<Object?> get props => [id, name, createdAt, updatedAt, columns, rows, showRowTotals];
}
