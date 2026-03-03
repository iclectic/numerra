import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

class Ledgers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get showRowTotals => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class ColumnDefinitions extends Table {
  TextColumn get id => text()();
  TextColumn get ledgerId => text().references(Ledgers, #id)();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get type => text()();
  BoolColumn get isComputed => boolean().withDefault(const Constant(false))();
  TextColumn get formula => text().nullable()();
  TextColumn get defaultValue => text().nullable()();
  BoolColumn get allowNull => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get categoryOptions => text().withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {id};
}

class Rows extends Table {
  TextColumn get id => text()();
  TextColumn get ledgerId => text().references(Ledgers, #id)();
  TextColumn get cellValues => text().withDefault(const Constant('{}'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Ledgers, ColumnDefinitions, Rows])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.addColumn(ledgers, ledgers.showRowTotals);
        }
      },
    );
  }

  // === Ledger CRUD ===

  Future<List<Ledger>> getAllLedgers() => select(ledgers).get();

  Stream<List<Ledger>> watchAllLedgers() => select(ledgers).watch();

  Future<Ledger> getLedgerById(String id) =>
      (select(ledgers)..where((t) => t.id.equals(id))).getSingle();

  Stream<Ledger> watchLedgerById(String id) =>
      (select(ledgers)..where((t) => t.id.equals(id))).watchSingle();

  Future<int> insertLedger(LedgersCompanion entry) =>
      into(ledgers).insert(entry);

  Future<bool> updateLedger(LedgersCompanion entry) =>
      update(ledgers).replace(entry);

  Future<int> deleteLedgerById(String id) =>
      (delete(ledgers)..where((t) => t.id.equals(id))).go();

  // === ColumnDefinition CRUD ===

  Future<List<ColumnDefinition>> getColumnsForLedger(String ledgerId) =>
      (select(columnDefinitions)
            ..where((t) => t.ledgerId.equals(ledgerId))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

  Stream<List<ColumnDefinition>> watchColumnsForLedger(String ledgerId) =>
      (select(columnDefinitions)
            ..where((t) => t.ledgerId.equals(ledgerId))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .watch();

  Future<int> insertColumn(ColumnDefinitionsCompanion entry) =>
      into(columnDefinitions).insert(entry);

  Future<bool> updateColumn(ColumnDefinitionsCompanion entry) =>
      update(columnDefinitions).replace(entry);

  Future<int> deleteColumnById(String id) =>
      (delete(columnDefinitions)..where((t) => t.id.equals(id))).go();

  Future<int> deleteColumnsForLedger(String ledgerId) =>
      (delete(columnDefinitions)..where((t) => t.ledgerId.equals(ledgerId)))
          .go();

  // === Row CRUD ===

  Future<List<Row>> getRowsForLedger(String ledgerId) =>
      (select(rows)
            ..where((t) => t.ledgerId.equals(ledgerId))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

  Stream<List<Row>> watchRowsForLedger(String ledgerId) =>
      (select(rows)
            ..where((t) => t.ledgerId.equals(ledgerId))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .watch();

  Future<List<Row>> getRowsForLedgerPaginated(
    String ledgerId, {
    required int limit,
    required int offset,
  }) =>
      (select(rows)
            ..where((t) => t.ledgerId.equals(ledgerId))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)])
            ..limit(limit, offset: offset))
          .get();

  Future<int> getRowCountForLedger(String ledgerId) async {
    final count = countAll();
    final query = selectOnly(rows)
      ..addColumns([count])
      ..where(rows.ledgerId.equals(ledgerId));
    final result = await query.getSingle();
    return result.read(count) ?? 0;
  }

  Future<int> insertRow(RowsCompanion entry) => into(rows).insert(entry);

  Future<bool> updateRow(RowsCompanion entry) => update(rows).replace(entry);

  Future<int> deleteRowById(String id) =>
      (delete(rows)..where((t) => t.id.equals(id))).go();

  Future<int> deleteRowsForLedger(String ledgerId) =>
      (delete(rows)..where((t) => t.ledgerId.equals(ledgerId))).go();

  Future<void> updateCellValue(
    String rowId,
    String columnId,
    dynamic value,
  ) async {
    final row =
        await (select(rows)..where((t) => t.id.equals(rowId))).getSingle();
    final cellMap = jsonDecode(row.cellValues) as Map<String, dynamic>;
    cellMap[columnId] = value;
    await (update(rows)..where((t) => t.id.equals(rowId))).write(
      RowsCompanion(
        cellValues: Value(jsonEncode(cellMap)),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteLedgerCascade(String ledgerId) async {
    await transaction(() async {
      await deleteRowsForLedger(ledgerId);
      await deleteColumnsForLedger(ledgerId);
      await deleteLedgerById(ledgerId);
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'ledger_grith.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
