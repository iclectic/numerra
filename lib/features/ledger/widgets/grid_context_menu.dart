import 'package:flutter/material.dart';

class GridContextMenu {
  GridContextMenu._();

  static List<PopupMenuEntry<String>> buildItems(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return [
      const PopupMenuItem(
        value: 'insert_above',
        child: ListTile(
          leading: Icon(Icons.arrow_upward, size: 20),
          title: Text('Insert Row Above'),
          dense: true,
          contentPadding: EdgeInsets.zero,
        ),
      ),
      const PopupMenuItem(
        value: 'insert_below',
        child: ListTile(
          leading: Icon(Icons.arrow_downward, size: 20),
          title: Text('Insert Row Below'),
          dense: true,
          contentPadding: EdgeInsets.zero,
        ),
      ),
      const PopupMenuDivider(),
      PopupMenuItem(
        value: 'delete_row',
        child: ListTile(
          leading: Icon(Icons.delete, size: 20, color: colorScheme.error),
          title: Text('Delete Row',
              style: TextStyle(color: colorScheme.error)),
          dense: true,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    ];
  }
}
