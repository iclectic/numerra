import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/engine/computation_engine.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../../../core/utils/number_parser.dart';
import 'cell_editor.dart';
import 'column_header_cell.dart';
import 'grid_context_menu.dart';

class SpreadsheetGrid extends ConsumerStatefulWidget {
  final String ledgerId;
  final List<ColumnDefinition> columns;
  final List<RowData> rows;

  const SpreadsheetGrid({
    super.key,
    required this.ledgerId,
    required this.columns,
    required this.rows,
  });

  @override
  ConsumerState<SpreadsheetGrid> createState() => _SpreadsheetGridState();
}

class _SpreadsheetGridState extends ConsumerState<SpreadsheetGrid> {
  final ScrollController _verticalController = ScrollController();
  final ScrollController _horizontalController = ScrollController();
  final FocusNode _gridFocusNode = FocusNode();

  // Currently focused cell
  int _focusedRow = -1;
  int _focusedCol = -1;
  bool _isEditing = false;

  static const double _rowHeight = 44.0;
  static const double _headerHeight = 48.0;
  static const double _rowNumberWidth = 56.0;
  static const double _defaultColWidth = 140.0;
  static const double _totalColWidth = 120.0;

  List<ColumnDefinition> get _sortedColumns {
    final sorted = List<ColumnDefinition>.from(widget.columns);
    sorted.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return sorted;
  }

  @override
  void dispose() {
    _verticalController.dispose();
    _horizontalController.dispose();
    _gridFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final computation = ref.watch(computationResultProvider(widget.ledgerId));
    final columns = _sortedColumns;
    final rows = widget.rows;

    if (columns.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.table_chart_outlined,
                size: 64, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
            const SizedBox(height: 16),
            Text('No columns defined',
                style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      );
    }

    return KeyboardListener(
      focusNode: _gridFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Column(
        children: [
          // Spreadsheet area
          Expanded(
            child: _buildGrid(context, columns, rows, computation, colorScheme),
          ),
          // Totals row
          _buildTotalsRow(context, columns, computation, colorScheme),
        ],
      ),
    );
  }

  Widget _buildGrid(
    BuildContext context,
    List<ColumnDefinition> columns,
    List<RowData> rows,
    ComputationResult computation,
    ColorScheme colorScheme,
  ) {
    // Check if row totals are enabled
    final ledgers = ref.watch(allLedgersProvider).value ?? [];
    final ledger =
        ledgers.where((l) => l.id == widget.ledgerId).firstOrNull;
    final showRowTotals = ledger?.showRowTotals ?? false;

    final totalWidth = _rowNumberWidth +
        columns.length * _defaultColWidth +
        (showRowTotals ? _totalColWidth : 0);

    return Scrollbar(
      controller: _verticalController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _horizontalController,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: totalWidth,
          child: Column(
            children: [
              // Header row
              _buildHeaderRow(columns, showRowTotals, colorScheme),
              // Data rows (virtualised)
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            'No rows yet. Tap + to add a row.',
                            style: TextStyle(
                                color: colorScheme.onSurfaceVariant),
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _verticalController,
                        itemCount: rows.length,
                        itemExtent: _rowHeight,
                        itemBuilder: (context, rowIndex) {
                          return _buildDataRow(
                            context,
                            rowIndex,
                            rows[rowIndex],
                            columns,
                            computation,
                            showRowTotals,
                            colorScheme,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow(
    List<ColumnDefinition> columns,
    bool showRowTotals,
    ColorScheme colorScheme,
  ) {
    return Container(
      height: _headerHeight,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          // Row number header
          SizedBox(
            width: _rowNumberWidth,
            child: Center(
              child: Text(
                '#',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          // Column headers
          ...columns.asMap().entries.map((entry) {
            final colIndex = entry.key;
            final col = entry.value;
            return ColumnHeaderCell(
              column: col,
              width: _defaultColWidth,
              ledgerId: widget.ledgerId,
              columnIndex: colIndex,
              totalColumns: columns.length,
            );
          }),
          // Row total header
          if (showRowTotals)
            SizedBox(
              width: _totalColWidth,
              child: Center(
                child: Text(
                  'Row Total',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDataRow(
    BuildContext context,
    int rowIndex,
    RowData row,
    List<ColumnDefinition> columns,
    ComputationResult computation,
    bool showRowTotals,
    ColorScheme colorScheme,
  ) {
    final isEvenRow = rowIndex.isEven;

    return GestureDetector(
      onSecondaryTapDown: (details) {
        _showContextMenu(context, details.globalPosition, rowIndex, row);
      },
      onLongPress: () {
        _showContextMenuMobile(context, rowIndex, row);
      },
      child: Container(
        height: _rowHeight,
        decoration: BoxDecoration(
          color: isEvenRow
              ? colorScheme.surface
              : colorScheme.surfaceContainerLowest,
          border: Border(
            bottom: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          ),
        ),
        child: Row(
          children: [
            // Row number
            SizedBox(
              width: _rowNumberWidth,
              child: Center(
                child: Text(
                  '${rowIndex + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            // Data cells
            ...columns.asMap().entries.map((entry) {
              final colIndex = entry.key;
              final col = entry.value;
              final isFocused =
                  _focusedRow == rowIndex && _focusedCol == colIndex;
              final isEditingThis = isFocused && _isEditing;

              return _buildCell(
                context,
                rowIndex,
                colIndex,
                row,
                col,
                isFocused,
                isEditingThis,
                colorScheme,
              );
            }),
            // Row total
            if (showRowTotals)
              SizedBox(
                width: _totalColWidth,
                child: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                  ),
                  child: Text(
                    NumberParser.formatCurrency(
                        computation.rowTotals[row.id] ?? 0),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCell(
    BuildContext context,
    int rowIndex,
    int colIndex,
    RowData row,
    ColumnDefinition col,
    bool isFocused,
    bool isEditing,
    ColorScheme colorScheme,
  ) {
    final value = row.cellValues[col.id];

    if (isEditing) {
      return SizedBox(
        width: _defaultColWidth,
        child: CellEditor(
          column: col,
          initialValue: value,
          onSubmit: (newValue) {
            _commitEdit(row, col, value, newValue);
            setState(() => _isEditing = false);
          },
          onCancel: () => setState(() => _isEditing = false),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          _focusedRow = rowIndex;
          _focusedCol = colIndex;
          // On mobile, tap to edit immediately
          if (Theme.of(context).platform == TargetPlatform.iOS ||
              Theme.of(context).platform == TargetPlatform.android) {
            _isEditing = true;
          }
        });
      },
      onDoubleTap: () {
        setState(() {
          _focusedRow = rowIndex;
          _focusedCol = colIndex;
          _isEditing = true;
        });
      },
      child: Container(
        width: _defaultColWidth,
        height: _rowHeight,
        decoration: BoxDecoration(
          border: isFocused
              ? Border.all(color: colorScheme.primary, width: 2)
              : Border(
                  right: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: col.type.isNumeric
            ? Alignment.centerRight
            : Alignment.centerLeft,
        child: Text(
          _formatDisplayValue(value, col),
          style: TextStyle(
            fontSize: 13,
            color: col.type.isNumeric && value != null
                ? _getAmountColor(value, colorScheme)
                : colorScheme.onSurface,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
      ),
    );
  }

  Widget _buildTotalsRow(
    BuildContext context,
    List<ColumnDefinition> columns,
    ComputationResult computation,
    ColorScheme colorScheme,
  ) {
    return Container(
      height: _headerHeight,
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.3),
        border: Border(
          top: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),
      child: SingleChildScrollView(
        controller: ScrollController(),
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            SizedBox(
              width: _rowNumberWidth,
              child: Center(
                child: Text(
                  'Total',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ),
            ...columns.map((col) {
              if (!col.type.isNumeric) {
                return SizedBox(width: _defaultColWidth);
              }
              final total = computation.columnTotals[col.id] ?? 0.0;
              return SizedBox(
                width: _defaultColWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      NumberParser.formatCurrency(total),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: total < 0
                            ? colorScheme.error
                            : colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  String _formatDisplayValue(dynamic value, ColumnDefinition col) {
    if (value == null) return '';
    switch (col.type) {
      case ColumnType.currency:
        final num = NumberParser.tryParseDouble(value);
        if (num == null) return value.toString();
        return NumberParser.formatCurrency(num);
      case ColumnType.number:
        final num = NumberParser.tryParseDouble(value);
        if (num == null) return value.toString();
        return num.toStringAsFixed(num.truncateToDouble() == num ? 0 : 2);
      case ColumnType.date:
        final date = NumberParser.tryParseDate(value);
        if (date == null) return value.toString();
        return DateFormat.yMd().format(date);
      default:
        return value.toString();
    }
  }

  Color _getAmountColor(dynamic value, ColorScheme colorScheme) {
    final num = NumberParser.tryParseDouble(value);
    if (num == null) return colorScheme.onSurface;
    if (num < 0) return colorScheme.error;
    if (num > 0) return const Color(0xFF2E7D32);
    return colorScheme.onSurface;
  }

  void _commitEdit(
      RowData row, ColumnDefinition col, dynamic oldValue, dynamic newValue) {
    final actions = ref.read(ledgerActionsProvider);
    actions.updateCell(
      row.id,
      col.id,
      newValue,
      ledgerId: widget.ledgerId,
      oldValue: oldValue,
    );
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;
    final columns = _sortedColumns;
    final rows = widget.rows;

    if (_focusedRow < 0 || _focusedCol < 0) return;

    if (_isEditing) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        setState(() => _isEditing = false);
      }
      return;
    }

    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.f2) {
      setState(() => _isEditing = true);
      return;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (_focusedRow < rows.length - 1) {
        setState(() => _focusedRow++);
      }
    } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (_focusedRow > 0) {
        setState(() => _focusedRow--);
      }
    } else if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
        event.logicalKey == LogicalKeyboardKey.tab) {
      if (_focusedCol < columns.length - 1) {
        setState(() => _focusedCol++);
      } else if (_focusedRow < rows.length - 1) {
        setState(() {
          _focusedCol = 0;
          _focusedRow++;
        });
      }
    } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (_focusedCol > 0) {
        setState(() => _focusedCol--);
      }
    } else if (event.logicalKey == LogicalKeyboardKey.delete ||
        event.logicalKey == LogicalKeyboardKey.backspace) {
      // Clear cell
      if (_focusedRow >= 0 && _focusedCol >= 0) {
        final row = rows[_focusedRow];
        final col = columns[_focusedCol];
        _commitEdit(row, col, row.cellValues[col.id], null);
      }
    }
  }

  void _showContextMenu(
    BuildContext context,
    Offset position,
    int rowIndex,
    RowData row,
  ) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
          position.dx, position.dy, position.dx, position.dy),
      items: GridContextMenu.buildItems(context),
    ).then((value) {
      if (value != null) {
        _handleContextMenuAction(value, rowIndex, row);
      }
    });
  }

  void _showContextMenuMobile(
      BuildContext context, int rowIndex, RowData row) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Insert Row Above'),
              onTap: () {
                Navigator.pop(context);
                _handleContextMenuAction('insert_above', rowIndex, row);
              },
            ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Insert Row Below'),
              onTap: () {
                Navigator.pop(context);
                _handleContextMenuAction('insert_below', rowIndex, row);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete,
                  color: Theme.of(context).colorScheme.error),
              title: Text('Delete Row',
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.error)),
              onTap: () {
                Navigator.pop(context);
                _handleContextMenuAction('delete_row', rowIndex, row);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _handleContextMenuAction(String action, int rowIndex, RowData row) {
    final actions = ref.read(ledgerActionsProvider);
    switch (action) {
      case 'insert_above':
        actions.addRow(widget.ledgerId);
        break;
      case 'insert_below':
        actions.addRow(widget.ledgerId);
        break;
      case 'delete_row':
        actions.deleteRow(row.id, widget.ledgerId);
        break;
    }
  }
}
