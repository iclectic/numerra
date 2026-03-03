import 'package:flutter_test/flutter_test.dart';
import 'package:ledger_grith/core/models/models.dart';

void main() {
  group('ColumnDefinition', () {
    test('serializes to JSON and back', () {
      const col = ColumnDefinition(
        id: 'c1',
        name: 'Amount',
        type: ColumnType.currency,
        isComputed: false,
        allowNull: true,
        sortOrder: 3,
        categoryOptions: ['Food', 'Transport'],
      );

      final json = col.toJson();
      final restored = ColumnDefinition.fromJson(json);

      expect(restored.id, col.id);
      expect(restored.name, col.name);
      expect(restored.type, col.type);
      expect(restored.isComputed, col.isComputed);
      expect(restored.sortOrder, col.sortOrder);
      expect(restored.categoryOptions, col.categoryOptions);
    });

    test('round-trips through JSON string', () {
      const col = ColumnDefinition(
        id: 'c2',
        name: 'Date',
        type: ColumnType.date,
        sortOrder: 0,
      );

      final jsonStr = col.toJsonString();
      final restored = ColumnDefinition.fromJsonString(jsonStr);

      expect(restored, col);
    });
  });

  group('RowData', () {
    test('setCellValue returns new instance with updated value', () {
      final now = DateTime.now();
      final row = RowData(
        id: 'r1',
        ledgerId: 'l1',
        cellValues: {'c1': 'hello', 'c2': 42},
        createdAt: now,
        updatedAt: now,
      );

      final updated = row.setCellValue('c1', 'world');

      expect(updated.cellValues['c1'], 'world');
      expect(updated.cellValues['c2'], 42);
      // Original unchanged
      expect(row.cellValues['c1'], 'hello');
    });

    test('getCellValue returns correct value', () {
      final now = DateTime.now();
      final row = RowData(
        id: 'r1',
        ledgerId: 'l1',
        cellValues: {'c1': 'test', 'c2': 99.9},
        createdAt: now,
        updatedAt: now,
      );

      expect(row.getCellValue('c1'), 'test');
      expect(row.getCellValue('c2'), 99.9);
      expect(row.getCellValue('c3'), isNull);
    });

    test('cellValues JSON round-trip', () {
      final original = {'c1': 'text', 'c2': 42.5, 'c3': null};
      final jsonStr =
          RowData(
            id: 'r1',
            ledgerId: 'l1',
            cellValues: original,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ).cellValuesToJsonString();

      final restored = RowData.cellValuesFromJsonString(jsonStr);
      expect(restored['c1'], 'text');
      expect(restored['c2'], 42.5);
    });
  });

  group('ColumnType', () {
    test('isNumeric for currency and number', () {
      expect(ColumnType.currency.isNumeric, true);
      expect(ColumnType.number.isNumeric, true);
      expect(ColumnType.text.isNumeric, false);
      expect(ColumnType.date.isNumeric, false);
      expect(ColumnType.category.isNumeric, false);
    });

    test('fromString handles all values', () {
      for (final type in ColumnType.values) {
        expect(ColumnType.fromString(type.name), type);
      }
    });

    test('fromString defaults to text for unknown', () {
      expect(ColumnType.fromString('unknown'), ColumnType.text);
    });
  });

  group('UndoRedoStack', () {
    test('push and undo', () {
      final stack = UndoRedoStack();
      final action = UndoAction(
        type: UndoActionType.cellEdit,
        ledgerId: 'l1',
        previousState: {'value': 'old'},
        newState: {'value': 'new'},
        timestamp: DateTime.now(),
      );

      stack.push(action);
      expect(stack.canUndo, true);
      expect(stack.canRedo, false);

      final undone = stack.undo();
      expect(undone, action);
      expect(stack.canUndo, false);
      expect(stack.canRedo, true);
    });

    test('redo after undo', () {
      final stack = UndoRedoStack();
      final action = UndoAction(
        type: UndoActionType.cellEdit,
        ledgerId: 'l1',
        previousState: {'value': 'old'},
        newState: {'value': 'new'},
        timestamp: DateTime.now(),
      );

      stack.push(action);
      stack.undo();
      final redone = stack.redo();
      expect(redone, action);
      expect(stack.canUndo, true);
      expect(stack.canRedo, false);
    });

    test('push clears redo stack', () {
      final stack = UndoRedoStack();
      stack.push(UndoAction(
        type: UndoActionType.cellEdit,
        ledgerId: 'l1',
        previousState: {},
        newState: {},
        timestamp: DateTime.now(),
      ));
      stack.undo();
      expect(stack.canRedo, true);

      stack.push(UndoAction(
        type: UndoActionType.rowInsert,
        ledgerId: 'l1',
        previousState: {},
        newState: {},
        timestamp: DateTime.now(),
      ));
      expect(stack.canRedo, false);
    });

    test('respects max size of 20', () {
      final stack = UndoRedoStack();
      for (var i = 0; i < 25; i++) {
        stack.push(UndoAction(
          type: UndoActionType.cellEdit,
          ledgerId: 'l1',
          previousState: {'i': i},
          newState: {'i': i + 1},
          timestamp: DateTime.now(),
        ));
      }

      int count = 0;
      while (stack.canUndo) {
        stack.undo();
        count++;
      }
      expect(count, 20);
    });
  });

  group('Ledger', () {
    test('numericColumns filters correctly', () {
      final now = DateTime.now();
      final ledger = Ledger(
        id: 'l1',
        name: 'Test',
        createdAt: now,
        updatedAt: now,
        columns: const [
          ColumnDefinition(id: 'c1', name: 'Date', type: ColumnType.date, sortOrder: 0),
          ColumnDefinition(id: 'c2', name: 'Amt', type: ColumnType.currency, sortOrder: 1),
          ColumnDefinition(id: 'c3', name: 'Qty', type: ColumnType.number, sortOrder: 2),
          ColumnDefinition(id: 'c4', name: 'Desc', type: ColumnType.text, sortOrder: 3),
        ],
      );

      expect(ledger.numericColumns.length, 2);
      expect(ledger.numericColumns.map((c) => c.id), containsAll(['c2', 'c3']));
    });

    test('sortedColumns orders by sortOrder', () {
      final now = DateTime.now();
      final ledger = Ledger(
        id: 'l1',
        name: 'Test',
        createdAt: now,
        updatedAt: now,
        columns: const [
          ColumnDefinition(id: 'c3', name: 'C', type: ColumnType.text, sortOrder: 2),
          ColumnDefinition(id: 'c1', name: 'A', type: ColumnType.text, sortOrder: 0),
          ColumnDefinition(id: 'c2', name: 'B', type: ColumnType.text, sortOrder: 1),
        ],
      );

      final sorted = ledger.sortedColumns;
      expect(sorted[0].id, 'c1');
      expect(sorted[1].id, 'c2');
      expect(sorted[2].id, 'c3');
    });
  });
}
