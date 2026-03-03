import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../engine/computation_engine.dart';
import '../models/models.dart';
import '../repository/ledger_repository.dart';
import 'database_provider.dart';

/// Stream of all ledgers for the home screen.
final allLedgersProvider = StreamProvider<List<Ledger>>((ref) {
  final repo = ref.watch(ledgerRepositoryProvider);
  return repo.watchAllLedgers();
});

/// The currently selected ledger ID.
final selectedLedgerIdProvider = Provider<String?>((ref) => null);

/// Stream of columns for the selected ledger.
final ledgerColumnsProvider =
    StreamProvider.family<List<ColumnDefinition>, String>((ref, ledgerId) {
  final repo = ref.watch(ledgerRepositoryProvider);
  return repo.watchColumnsForLedger(ledgerId);
});

/// Stream of rows for the selected ledger.
final ledgerRowsProvider =
    StreamProvider.family<List<RowData>, String>((ref, ledgerId) {
  final repo = ref.watch(ledgerRepositoryProvider);
  return repo.watchRowsForLedger(ledgerId);
});

/// Chart configuration state per ledger.
final chartConfigProvider =
    NotifierProvider.family<ChartConfigNotifier, ChartConfig, String>(
  ChartConfigNotifier.new,
);

class ChartConfigNotifier extends Notifier<ChartConfig> {
  final String ledgerId;

  ChartConfigNotifier(this.ledgerId);

  @override
  ChartConfig build() {
    _initDefaults();
    return const ChartConfig();
  }

  Future<void> _initDefaults() async {
    final repo = ref.read(ledgerRepositoryProvider);
    final columns = await repo.getColumnsForLedger(ledgerId);

    String? amountId;
    String? dateId;
    String? categoryId;

    for (final col in columns) {
      if (col.type == ColumnType.currency) amountId ??= col.id;
      if (col.type == ColumnType.date) dateId ??= col.id;
      if (col.type == ColumnType.category) categoryId ??= col.id;
    }

    state = state.copyWith(
      amountColumnId: amountId,
      dateColumnId: dateId,
      groupingColumnId: categoryId,
    );
  }

  void setAmountColumn(String? id) =>
      state = state.copyWith(amountColumnId: id);
  void setDateColumn(String? id) => state = state.copyWith(dateColumnId: id);
  void setGroupingColumn(String? id) =>
      state = state.copyWith(groupingColumnId: id);
  void setTimeRange(ChartTimeRange range) =>
      state = state.copyWith(timeRange: range);
  void togglePieChart() =>
      state = state.copyWith(showPieChart: !state.showPieChart);
}

/// Debounced computation results provider.
/// Recomputes when rows or columns change, but with a debounce for typing.
final computationResultProvider =
    Provider.family<ComputationResult, String>((ref, ledgerId) {
  final columnsAsync = ref.watch(ledgerColumnsProvider(ledgerId));
  final rowsAsync = ref.watch(ledgerRowsProvider(ledgerId));
  final chartConfig = ref.watch(chartConfigProvider(ledgerId));

  final columns = columnsAsync.value ?? [];
  final rows = rowsAsync.value ?? [];

  if (columns.isEmpty) return const ComputationResult();

  return ComputationEngine.compute(
    columns: columns,
    rows: rows,
    amountColumnId: chartConfig.amountColumnId,
    dateColumnId: chartConfig.dateColumnId,
    categoryColumnId: chartConfig.groupingColumnId,
    computeRowTotals: true,
    filterStartDate: chartConfig.timeRange.startDate,
  );
});

/// Undo/Redo stack per ledger.
final undoRedoProvider =
    NotifierProvider.family<UndoRedoNotifier, UndoRedoState, String>(
  UndoRedoNotifier.new,
);

class UndoRedoState {
  final bool canUndo;
  final bool canRedo;

  const UndoRedoState({this.canUndo = false, this.canRedo = false});
}

class UndoRedoNotifier extends Notifier<UndoRedoState> {
  final String ledgerId;
  final UndoRedoStack _stack = UndoRedoStack();

  UndoRedoNotifier(this.ledgerId);

  @override
  UndoRedoState build() => const UndoRedoState();

  void pushAction(UndoAction action) {
    _stack.push(action);
    _updateState();
  }

  Future<void> undo() async {
    final action = _stack.undo();
    if (action == null) return;
    await _applyState(action.previousState, action.type);
    _updateState();
  }

  Future<void> redo() async {
    final action = _stack.redo();
    if (action == null) return;
    await _applyState(action.newState, action.type);
    _updateState();
  }

  Future<void> _applyState(
      Map<String, dynamic> stateData, UndoActionType type) async {
    final repo = ref.read(ledgerRepositoryProvider);
    switch (type) {
      case UndoActionType.cellEdit:
        final rowId = stateData['rowId'] as String;
        final columnId = stateData['columnId'] as String;
        final value = stateData['value'];
        await repo.updateCellValue(rowId, columnId, value);
        break;
      case UndoActionType.rowInsert:
        final rowId = stateData['rowId'] as String;
        await repo.deleteRow(rowId, ledgerId);
        break;
      case UndoActionType.rowDelete:
        final rowData = stateData['rowData'] as Map<String, dynamic>?;
        if (rowData != null) {
          await repo.addRow(ledgerId, initialValues: rowData);
        }
        break;
      case UndoActionType.columnInsert:
        final colId = stateData['columnId'] as String;
        await repo.deleteColumn(colId, ledgerId);
        break;
      case UndoActionType.columnDelete:
        final name = stateData['name'] as String? ?? 'Column';
        final typeStr = stateData['type'] as String? ?? 'text';
        await repo.addColumn(
          ledgerId,
          name: name,
          type: ColumnType.fromString(typeStr),
        );
        break;
      case UndoActionType.columnRename:
        final colId = stateData['columnId'] as String;
        final name = stateData['name'] as String;
        await repo.updateColumnName(colId, name);
        break;
      case UndoActionType.columnReorder:
        final order = (stateData['order'] as List?)?.cast<String>() ?? [];
        await repo.reorderColumns(order);
        break;
    }
  }

  void _updateState() {
    state = UndoRedoState(
      canUndo: _stack.canUndo,
      canRedo: _stack.canRedo,
    );
  }
}

/// Provider for ledger actions (create, delete, etc.)
final ledgerActionsProvider = Provider<LedgerActions>((ref) {
  return LedgerActions(ref);
});

class LedgerActions {
  final Ref _ref;

  LedgerActions(this._ref);

  LedgerRepository get _repo => _ref.read(ledgerRepositoryProvider);

  Future<Ledger> createLedger(String name) => _repo.createLedger(name);

  Future<void> deleteLedger(String ledgerId) => _repo.deleteLedger(ledgerId);

  Future<void> renameLedger(String ledgerId, String newName) =>
      _repo.updateLedgerName(ledgerId, newName);

  Future<RowData> addRow(String ledgerId, {Map<String, dynamic>? values}) =>
      _repo.addRow(ledgerId, initialValues: values);

  Future<void> deleteRow(String rowId, String ledgerId) =>
      _repo.deleteRow(rowId, ledgerId);

  Future<void> updateCell(
    String rowId,
    String columnId,
    dynamic value, {
    String? ledgerId,
    dynamic oldValue,
  }) async {
    await _repo.updateCellValue(rowId, columnId, value);

    // Push to undo stack
    if (ledgerId != null) {
      _ref.read(undoRedoProvider(ledgerId).notifier).pushAction(UndoAction(
        type: UndoActionType.cellEdit,
        ledgerId: ledgerId,
        previousState: {
          'rowId': rowId,
          'columnId': columnId,
          'value': oldValue,
        },
        newState: {
          'rowId': rowId,
          'columnId': columnId,
          'value': value,
        },
        timestamp: DateTime.now(),
      ));
    }
  }

  Future<ColumnDefinition> addColumn(
    String ledgerId, {
    required String name,
    required ColumnType type,
    List<String> categoryOptions = const [],
  }) =>
      _repo.addColumn(
        ledgerId,
        name: name,
        type: type,
        categoryOptions: categoryOptions,
      );

  Future<void> deleteColumn(String columnId, String ledgerId) =>
      _repo.deleteColumn(columnId, ledgerId);

  Future<void> renameColumn(String columnId, String newName) =>
      _repo.updateColumnName(columnId, newName);

  Future<void> reorderColumns(List<String> columnIds) =>
      _repo.reorderColumns(columnIds);

  Future<void> updateColumnCategoryOptions(
          String columnId, List<String> options) =>
      _repo.updateColumnCategoryOptions(columnId, options);

  Future<void> toggleRowTotals(String ledgerId, bool show) =>
      _repo.updateLedgerShowRowTotals(ledgerId, show);
}
