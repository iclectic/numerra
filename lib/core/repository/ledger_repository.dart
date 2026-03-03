import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/database.dart';
import '../models/models.dart' as models;

const _uuid = Uuid();

/// Repository that bridges between domain models and the Drift database.
/// Structured so a cloud sync layer can be added later.
class LedgerRepository {
  final AppDatabase _db;

  LedgerRepository(this._db);

  // === Ledgers ===

  Stream<List<models.Ledger>> watchAllLedgers() {
    return _db.watchAllLedgers().asyncMap((dbLedgers) async {
      final result = <models.Ledger>[];
      for (final dbLedger in dbLedgers) {
        result.add(await _mapLedgerFromDb(dbLedger));
      }
      return result;
    });
  }

  Future<List<models.Ledger>> getAllLedgers() async {
    final dbLedgers = await _db.getAllLedgers();
    final result = <models.Ledger>[];
    for (final dbLedger in dbLedgers) {
      result.add(await _mapLedgerFromDb(dbLedger));
    }
    return result;
  }

  Future<models.Ledger> getLedgerById(String id) async {
    final dbLedger = await _db.getLedgerById(id);
    return _mapLedgerFromDb(dbLedger);
  }

  Stream<models.Ledger> watchLedgerById(String id) {
    return _db.watchLedgerById(id).asyncMap((dbLedger) async {
      return _mapLedgerFromDb(dbLedger);
    });
  }

  /// Watch only columns for a ledger (lightweight).
  Stream<List<models.ColumnDefinition>> watchColumnsForLedger(String ledgerId) {
    return _db.watchColumnsForLedger(ledgerId).map((dbCols) {
      return dbCols.map(_mapColumnFromDb).toList();
    });
  }

  /// Watch only rows for a ledger (lightweight).
  Stream<List<models.RowData>> watchRowsForLedger(String ledgerId) {
    return _db.watchRowsForLedger(ledgerId).map((dbRows) {
      return dbRows.map(_mapRowFromDb).toList();
    });
  }

  Future<models.Ledger> createLedger(String name) async {
    final id = _uuid.v4();
    final now = DateTime.now();

    await _db.insertLedger(LedgersCompanion.insert(
      id: id,
      name: name,
      createdAt: now,
      updatedAt: now,
    ));

    // Create default columns
    await _createDefaultColumns(id);

    return getLedgerById(id);
  }

  Future<void> updateLedgerName(String ledgerId, String newName) async {
    await ((_db.update(_db.ledgers))..where((t) => t.id.equals(ledgerId)))
        .write(LedgersCompanion(
      name: Value(newName),
      updatedAt: Value(DateTime.now()),
    ));
  }

  Future<void> updateLedgerShowRowTotals(String ledgerId, bool show) async {
    await ((_db.update(_db.ledgers))..where((t) => t.id.equals(ledgerId)))
        .write(LedgersCompanion(
      showRowTotals: Value(show),
      updatedAt: Value(DateTime.now()),
    ));
  }

  Future<void> deleteLedger(String ledgerId) async {
    await _db.deleteLedgerCascade(ledgerId);
  }

  // === Columns ===

  Future<List<models.ColumnDefinition>> getColumnsForLedger(String ledgerId) async {
    final dbCols = await _db.getColumnsForLedger(ledgerId);
    return dbCols.map(_mapColumnFromDb).toList();
  }

  Future<models.ColumnDefinition> addColumn(
    String ledgerId, {
    required String name,
    required models.ColumnType type,
    int? sortOrder,
    List<String> categoryOptions = const [],
  }) async {
    final id = _uuid.v4();
    final existingCols = await _db.getColumnsForLedger(ledgerId);
    final order = sortOrder ?? existingCols.length;

    await _db.insertColumn(ColumnDefinitionsCompanion.insert(
      id: id,
      ledgerId: ledgerId,
      name: name,
      type: type.name,
      sortOrder: Value(order),
      categoryOptions: Value(jsonEncode(categoryOptions)),
    ));

    await _touchLedger(ledgerId);
    return _mapColumnFromDb(
      await ((_db.select(_db.columnDefinitions))
            ..where((t) => t.id.equals(id)))
          .getSingle(),
    );
  }

  Future<void> updateColumnName(String columnId, String newName) async {
    await ((_db.update(_db.columnDefinitions))
          ..where((t) => t.id.equals(columnId)))
        .write(ColumnDefinitionsCompanion(name: Value(newName)));
  }

  Future<void> updateColumnSortOrder(String columnId, int sortOrder) async {
    await ((_db.update(_db.columnDefinitions))
          ..where((t) => t.id.equals(columnId)))
        .write(ColumnDefinitionsCompanion(sortOrder: Value(sortOrder)));
  }

  Future<void> updateColumnCategoryOptions(
      String columnId, List<String> options) async {
    await ((_db.update(_db.columnDefinitions))
          ..where((t) => t.id.equals(columnId)))
        .write(ColumnDefinitionsCompanion(
            categoryOptions: Value(jsonEncode(options))));
  }

  Future<void> reorderColumns(List<String> columnIds) async {
    for (var i = 0; i < columnIds.length; i++) {
      await updateColumnSortOrder(columnIds[i], i);
    }
  }

  Future<void> deleteColumn(String columnId, String ledgerId) async {
    // Remove column data from all rows
    final dbRows = await _db.getRowsForLedger(ledgerId);
    for (final row in dbRows) {
      final cellMap = jsonDecode(row.cellValues) as Map<String, dynamic>;
      cellMap.remove(columnId);
      await ((_db.update(_db.rows))..where((t) => t.id.equals(row.id)))
          .write(RowsCompanion(
        cellValues: Value(jsonEncode(cellMap)),
        updatedAt: Value(DateTime.now()),
      ));
    }
    await _db.deleteColumnById(columnId);
    await _touchLedger(ledgerId);
  }

  // === Rows ===

  Future<List<models.RowData>> getRowsForLedger(String ledgerId) async {
    final dbRows = await _db.getRowsForLedger(ledgerId);
    return dbRows.map(_mapRowFromDb).toList();
  }

  Future<List<models.RowData>> getRowsPaginated(
    String ledgerId, {
    required int limit,
    required int offset,
  }) async {
    final dbRows = await _db.getRowsForLedgerPaginated(
      ledgerId,
      limit: limit,
      offset: offset,
    );
    return dbRows.map(_mapRowFromDb).toList();
  }

  Future<int> getRowCount(String ledgerId) async {
    return _db.getRowCountForLedger(ledgerId);
  }

  Future<models.RowData> addRow(
    String ledgerId, {
    Map<String, dynamic>? initialValues,
    int? sortOrder,
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now();
    final rowCount = await getRowCount(ledgerId);
    final order = sortOrder ?? rowCount;

    // Build default values from columns
    final columns = await getColumnsForLedger(ledgerId);
    final cellValues = <String, dynamic>{};
    for (final col in columns) {
      if (col.defaultValue != null) {
        cellValues[col.id] = col.defaultValue;
      }
    }
    if (initialValues != null) {
      cellValues.addAll(initialValues);
    }

    await _db.insertRow(RowsCompanion.insert(
      id: id,
      ledgerId: ledgerId,
      cellValues: Value(jsonEncode(cellValues)),
      createdAt: now,
      updatedAt: now,
      sortOrder: Value(order),
    ));

    await _touchLedger(ledgerId);
    return _mapRowFromDb(
      await ((_db.select(_db.rows))..where((t) => t.id.equals(id)))
          .getSingle(),
    );
  }

  Future<void> updateCellValue(
    String rowId,
    String columnId,
    dynamic value,
  ) async {
    await _db.updateCellValue(rowId, columnId, value);
  }

  Future<void> updateRowSortOrder(String rowId, int sortOrder) async {
    await ((_db.update(_db.rows))..where((t) => t.id.equals(rowId)))
        .write(RowsCompanion(sortOrder: Value(sortOrder)));
  }

  Future<void> deleteRow(String rowId, String ledgerId) async {
    await _db.deleteRowById(rowId);
    await _touchLedger(ledgerId);
  }

  // === Bulk operations (for CSV import) ===

  Future<void> importRows(
    String ledgerId,
    List<models.ColumnDefinition> columns,
    List<Map<String, dynamic>> rowValues,
  ) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      for (var i = 0; i < rowValues.length; i++) {
        await _db.insertRow(RowsCompanion.insert(
          id: _uuid.v4(),
          ledgerId: ledgerId,
          cellValues: Value(jsonEncode(rowValues[i])),
          createdAt: now,
          updatedAt: now,
          sortOrder: Value(i),
        ));
      }
    });
    await _touchLedger(ledgerId);
  }

  // === Private helpers ===

  Future<void> _createDefaultColumns(String ledgerId) async {
    final defaults = [
      (name: 'Date', type: models.ColumnType.date, order: 0),
      (name: 'Description', type: models.ColumnType.text, order: 1),
      (name: 'Category', type: models.ColumnType.category, order: 2),
      (name: 'Amount', type: models.ColumnType.currency, order: 3),
    ];

    for (final col in defaults) {
      await _db.insertColumn(ColumnDefinitionsCompanion.insert(
        id: _uuid.v4(),
        ledgerId: ledgerId,
        name: col.name,
        type: col.type.name,
        sortOrder: Value(col.order),
        categoryOptions: Value(col.type == models.ColumnType.category
            ? jsonEncode([
                'Food',
                'Transport',
                'Housing',
                'Utilities',
                'Entertainment',
                'Shopping',
                'Healthcare',
                'Other',
              ])
            : '[]'),
      ));
    }
  }

  Future<void> _touchLedger(String ledgerId) async {
    await ((_db.update(_db.ledgers))..where((t) => t.id.equals(ledgerId)))
        .write(LedgersCompanion(updatedAt: Value(DateTime.now())));
  }

  Future<models.Ledger> _mapLedgerFromDb(Ledger dbLedger) async {
    final dbCols = await _db.getColumnsForLedger(dbLedger.id);
    final dbRows = await _db.getRowsForLedger(dbLedger.id);

    return models.Ledger(
      id: dbLedger.id,
      name: dbLedger.name,
      createdAt: dbLedger.createdAt,
      updatedAt: dbLedger.updatedAt,
      showRowTotals: dbLedger.showRowTotals,
      columns: dbCols.map(_mapColumnFromDb).toList(),
      rows: dbRows.map(_mapRowFromDb).toList(),
    );
  }

  models.ColumnDefinition _mapColumnFromDb(ColumnDefinition dbCol) {
    List<String> catOptions = [];
    try {
      final decoded = jsonDecode(dbCol.categoryOptions);
      if (decoded is List) {
        catOptions = decoded.cast<String>();
      }
    } catch (_) {}

    return models.ColumnDefinition(
      id: dbCol.id,
      name: dbCol.name,
      type: models.ColumnType.fromString(dbCol.type),
      isComputed: dbCol.isComputed,
      formula: dbCol.formula,
      defaultValue: dbCol.defaultValue,
      allowNull: dbCol.allowNull,
      sortOrder: dbCol.sortOrder,
      categoryOptions: catOptions,
    );
  }

  models.RowData _mapRowFromDb(Row dbRow) {
    Map<String, dynamic> cellValues = {};
    try {
      final decoded = jsonDecode(dbRow.cellValues);
      if (decoded is Map<String, dynamic>) {
        cellValues = decoded;
      }
    } catch (_) {}

    return models.RowData(
      id: dbRow.id,
      ledgerId: dbRow.ledgerId,
      cellValues: cellValues,
      createdAt: dbRow.createdAt,
      updatedAt: dbRow.updatedAt,
      sortOrder: dbRow.sortOrder,
    );
  }
}
