import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';

class ColumnHeaderCell extends ConsumerWidget {
  final ColumnDefinition column;
  final double width;
  final String ledgerId;
  final int columnIndex;
  final int totalColumns;

  const ColumnHeaderCell({
    super.key,
    required this.column,
    required this.width,
    required this.ledgerId,
    required this.columnIndex,
    required this.totalColumns,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onSecondaryTapDown: (details) {
        _showColumnMenu(context, ref, details.globalPosition);
      },
      onLongPress: () {
        _showColumnMenuMobile(context, ref);
      },
      child: Container(
        width: width,
        height: 48,
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    column.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: colorScheme.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  Text(
                    column.type.displayName,
                    style: TextStyle(
                      fontSize: 10,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              _getTypeIcon(column.type),
              size: 14,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  IconData _getTypeIcon(ColumnType type) {
    switch (type) {
      case ColumnType.text:
        return Icons.text_fields;
      case ColumnType.number:
        return Icons.tag;
      case ColumnType.currency:
        return Icons.attach_money;
      case ColumnType.date:
        return Icons.calendar_today;
      case ColumnType.category:
        return Icons.category;
    }
  }

  void _showColumnMenu(
      BuildContext context, WidgetRef ref, Offset position) {
    final colorScheme = Theme.of(context).colorScheme;
    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
          position.dx, position.dy, position.dx, position.dy),
      items: _buildMenuItems(colorScheme),
    ).then((value) {
      if (value != null && context.mounted) {
        _handleAction(context, ref, value);
      }
    });
  }

  void _showColumnMenuMobile(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                column.name,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Rename Column'),
              onTap: () {
                Navigator.pop(ctx);
                _handleAction(context, ref, 'rename');
              },
            ),
            if (columnIndex > 0)
              ListTile(
                leading: const Icon(Icons.arrow_back),
                title: const Text('Move Left'),
                onTap: () {
                  Navigator.pop(ctx);
                  _handleAction(context, ref, 'move_left');
                },
              ),
            if (columnIndex < totalColumns - 1)
              ListTile(
                leading: const Icon(Icons.arrow_forward),
                title: const Text('Move Right'),
                onTap: () {
                  Navigator.pop(ctx);
                  _handleAction(context, ref, 'move_right');
                },
              ),
            ListTile(
              leading: Icon(Icons.delete, color: colorScheme.error),
              title: Text('Delete Column',
                  style: TextStyle(color: colorScheme.error)),
              onTap: () {
                Navigator.pop(ctx);
                _handleAction(context, ref, 'delete');
              },
            ),
          ],
        ),
      ),
    );
  }

  List<PopupMenuEntry<String>> _buildMenuItems(ColorScheme colorScheme) {
    return [
      const PopupMenuItem(value: 'rename', child: Text('Rename Column')),
      if (columnIndex > 0)
        const PopupMenuItem(value: 'move_left', child: Text('Move Left')),
      if (columnIndex < totalColumns - 1)
        const PopupMenuItem(value: 'move_right', child: Text('Move Right')),
      const PopupMenuDivider(),
      PopupMenuItem(
        value: 'delete',
        child: Text('Delete Column',
            style: TextStyle(color: colorScheme.error)),
      ),
    ];
  }

  void _handleAction(BuildContext context, WidgetRef ref, String action) async {
    final actions = ref.read(ledgerActionsProvider);
    final columns =
        ref.read(ledgerColumnsProvider(ledgerId)).value ?? [];
    final sorted = List<ColumnDefinition>.from(columns)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    switch (action) {
      case 'rename':
        final controller = TextEditingController(text: column.name);
        final newName = await showDialog<String>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Rename Column'),
            content: TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Column Name'),
              onSubmitted: (v) => Navigator.of(context).pop(v),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).pop(controller.text),
                child: const Text('Rename'),
              ),
            ],
          ),
        );
        controller.dispose();
        if (newName != null && newName.isNotEmpty) {
          await actions.renameColumn(column.id, newName);
        }
        break;
      case 'move_left':
        if (columnIndex > 0) {
          final ids = sorted.map((c) => c.id).toList();
          final temp = ids[columnIndex];
          ids[columnIndex] = ids[columnIndex - 1];
          ids[columnIndex - 1] = temp;
          await actions.reorderColumns(ids);
        }
        break;
      case 'move_right':
        if (columnIndex < totalColumns - 1) {
          final ids = sorted.map((c) => c.id).toList();
          final temp = ids[columnIndex];
          ids[columnIndex] = ids[columnIndex + 1];
          ids[columnIndex + 1] = temp;
          await actions.reorderColumns(ids);
        }
        break;
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Column'),
            content: Text(
                'Delete "${column.name}"? All data in this column will be lost.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          await actions.deleteColumn(column.id, ledgerId);
        }
        break;
    }
  }
}
