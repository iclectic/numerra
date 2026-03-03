import 'package:equatable/equatable.dart';

enum UndoActionType {
  cellEdit,
  rowInsert,
  rowDelete,
  columnInsert,
  columnDelete,
  columnRename,
  columnReorder,
}

class UndoAction extends Equatable {
  final UndoActionType type;
  final String ledgerId;
  final Map<String, dynamic> previousState;
  final Map<String, dynamic> newState;
  final DateTime timestamp;

  const UndoAction({
    required this.type,
    required this.ledgerId,
    required this.previousState,
    required this.newState,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [type, ledgerId, previousState, newState, timestamp];
}

class UndoRedoStack {
  final List<UndoAction> _undoStack = [];
  final List<UndoAction> _redoStack = [];
  static const int maxSize = 20;

  List<UndoAction> get undoStack => List.unmodifiable(_undoStack);
  List<UndoAction> get redoStack => List.unmodifiable(_redoStack);

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  void push(UndoAction action) {
    _undoStack.add(action);
    if (_undoStack.length > maxSize) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  UndoAction? undo() {
    if (!canUndo) return null;
    final action = _undoStack.removeLast();
    _redoStack.add(action);
    return action;
  }

  UndoAction? redo() {
    if (!canRedo) return null;
    final action = _redoStack.removeLast();
    _undoStack.add(action);
    return action;
  }

  void clear() {
    _undoStack.clear();
    _redoStack.clear();
  }
}
