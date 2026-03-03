import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ledger_grith/core/models/models.dart';
import 'package:ledger_grith/features/ledger/widgets/spreadsheet_grid.dart';

void main() {
  final now = DateTime.now();

  final columns = [
    const ColumnDefinition(
        id: 'c1', name: 'Date', type: ColumnType.date, sortOrder: 0),
    const ColumnDefinition(
        id: 'c2', name: 'Description', type: ColumnType.text, sortOrder: 1),
    const ColumnDefinition(
        id: 'c3', name: 'Category', type: ColumnType.category, sortOrder: 2),
    const ColumnDefinition(
        id: 'c4', name: 'Amount', type: ColumnType.currency, sortOrder: 3),
  ];

  final rows = [
    RowData(
      id: 'r1',
      ledgerId: 'l1',
      cellValues: {
        'c1': '2024-01-15',
        'c2': 'Coffee',
        'c3': 'Food',
        'c4': -4.50,
      },
      createdAt: now,
      updatedAt: now,
    ),
    RowData(
      id: 'r2',
      ledgerId: 'l1',
      cellValues: {
        'c1': '2024-01-16',
        'c2': 'Bus fare',
        'c3': 'Transport',
        'c4': -2.00,
      },
      createdAt: now,
      updatedAt: now,
    ),
  ];

  group('SpreadsheetGrid widget', () {
    testWidgets('renders column headers', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SpreadsheetGrid(
                ledgerId: 'l1',
                columns: columns,
                rows: rows,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Description'), findsOneWidget);
      expect(find.text('Category'), findsOneWidget);
      expect(find.text('Amount'), findsOneWidget);
    });

    testWidgets('renders row numbers', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SpreadsheetGrid(
                ledgerId: 'l1',
                columns: columns,
                rows: rows,
              ),
            ),
          ),
        ),
      );

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('renders cell values', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SpreadsheetGrid(
                ledgerId: 'l1',
                columns: columns,
                rows: rows,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Coffee'), findsOneWidget);
      expect(find.text('Bus fare'), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Transport'), findsOneWidget);
    });

    testWidgets('shows empty state when no rows', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SpreadsheetGrid(
                ledgerId: 'l1',
                columns: columns,
                rows: const [],
              ),
            ),
          ),
        ),
      );

      expect(find.text('No rows yet. Tap + to add a row.'), findsOneWidget);
    });

    testWidgets('shows empty state when no columns', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SpreadsheetGrid(
                ledgerId: 'l1',
                columns: const [],
                rows: const [],
              ),
            ),
          ),
        ),
      );

      expect(find.text('No columns defined'), findsOneWidget);
    });

    testWidgets('displays totals row', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SpreadsheetGrid(
                ledgerId: 'l1',
                columns: columns,
                rows: rows,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Total'), findsOneWidget);
    });
  });
}
