import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/models/models.dart';
import '../../../core/utils/number_parser.dart';

class CellEditor extends StatefulWidget {
  final ColumnDefinition column;
  final dynamic initialValue;
  final ValueChanged<dynamic> onSubmit;
  final VoidCallback onCancel;

  const CellEditor({
    super.key,
    required this.column,
    required this.initialValue,
    required this.onSubmit,
    required this.onCancel,
  });

  @override
  State<CellEditor> createState() => _CellEditorState();
}

class _CellEditorState extends State<CellEditor> {
  late TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: _formatForEditing(widget.initialValue),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String _formatForEditing(dynamic value) {
    if (value == null) return '';
    if (widget.column.type == ColumnType.date) {
      final date = NumberParser.tryParseDate(value);
      if (date != null) return DateFormat('yyyy-MM-dd').format(date);
    }
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    switch (widget.column.type) {
      case ColumnType.date:
        return _buildDateEditor(colorScheme);
      case ColumnType.category:
        return _buildCategoryEditor(colorScheme);
      default:
        return _buildTextEditor(colorScheme);
    }
  }

  Widget _buildTextEditor(ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.primary, width: 2),
        color: colorScheme.surface,
      ),
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        style: const TextStyle(fontSize: 13),
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          isDense: true,
        ),
        textAlign: widget.column.type.isNumeric
            ? TextAlign.right
            : TextAlign.left,
        keyboardType: widget.column.type.isNumeric
            ? const TextInputType.numberWithOptions(decimal: true, signed: true)
            : TextInputType.text,
        onSubmitted: (_) => _submit(),
        onTapOutside: (_) => _submit(),
      ),
    );
  }

  Widget _buildDateEditor(ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.primary, width: 2),
        color: colorScheme.surface,
      ),
      child: InkWell(
        onTap: () async {
          final initialDate =
              NumberParser.tryParseDate(widget.initialValue) ?? DateTime.now();
          final picked = await showDatePicker(
            context: context,
            initialDate: initialDate,
            firstDate: DateTime(2000),
            lastDate: DateTime(2100),
          );
          if (picked != null) {
            widget.onSubmit(picked.toIso8601String());
          } else {
            widget.onCancel();
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _controller.text.isEmpty ? 'Pick date...' : _controller.text,
                  style: TextStyle(
                    fontSize: 13,
                    color: _controller.text.isEmpty
                        ? colorScheme.onSurfaceVariant
                        : colorScheme.onSurface,
                  ),
                ),
              ),
              Icon(Icons.calendar_today,
                  size: 16, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryEditor(ColorScheme colorScheme) {
    final options = widget.column.categoryOptions;
    final currentValue = widget.initialValue?.toString();

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.primary, width: 2),
        color: colorScheme.surface,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: options.contains(currentValue) ? currentValue : null,
          isExpanded: true,
          isDense: true,
          hint: Text('Select...', style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant)),
          style: TextStyle(fontSize: 13, color: colorScheme.onSurface),
          items: [
            const DropdownMenuItem<String>(
              value: '',
              child: Text('(None)', style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic)),
            ),
            ...options.map((opt) => DropdownMenuItem(
                  value: opt,
                  child: Text(opt, style: const TextStyle(fontSize: 13)),
                )),
          ],
          onChanged: (value) {
            widget.onSubmit(value == '' ? null : value);
          },
        ),
      ),
    );
  }

  void _submit() {
    final text = _controller.text.trim();
    dynamic parsedValue;

    if (text.isEmpty) {
      parsedValue = null;
    } else {
      switch (widget.column.type) {
        case ColumnType.currency:
        case ColumnType.number:
          parsedValue = NumberParser.tryParseDouble(text);
          if (parsedValue == null && text.isNotEmpty) {
            // Keep as string if can't parse — don't crash
            parsedValue = text;
          }
          break;
        case ColumnType.date:
          final date = NumberParser.tryParseDate(text);
          parsedValue = date?.toIso8601String() ?? text;
          break;
        default:
          parsedValue = text;
      }
    }

    widget.onSubmit(parsedValue);
  }
}
