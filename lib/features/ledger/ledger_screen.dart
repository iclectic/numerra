import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/providers.dart';
import '../../core/utils/csv_utils.dart';
import 'widgets/spreadsheet_grid.dart';
import 'widgets/add_column_dialog.dart';
import 'widgets/chart_panel.dart';
import 'widgets/csv_import_dialog.dart';

class LedgerScreen extends ConsumerStatefulWidget {
  final String ledgerId;

  const LedgerScreen({super.key, required this.ledgerId});

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final columnsAsync = ref.watch(ledgerColumnsProvider(widget.ledgerId));
    final rowsAsync = ref.watch(ledgerRowsProvider(widget.ledgerId));
    final undoRedo = ref.watch(undoRedoProvider(widget.ledgerId));

    return Scaffold(
      appBar: AppBar(
        title: columnsAsync.when(
          data: (_) {
            final ledgers = ref.watch(allLedgersProvider).value ?? [];
            final ledger = ledgers.where((l) => l.id == widget.ledgerId).firstOrNull;
            return Text(
              ledger?.name ?? 'Ledger',
              style: const TextStyle(fontWeight: FontWeight.w600),
            );
          },
          loading: () => const Text('Loading...'),
          error: (_, _) => const Text('Error'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo),
            tooltip: 'Undo',
            onPressed: undoRedo.canUndo
                ? () => ref
                    .read(undoRedoProvider(widget.ledgerId).notifier)
                    .undo()
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.redo),
            tooltip: 'Redo',
            onPressed: undoRedo.canRedo
                ? () => ref
                    .read(undoRedoProvider(widget.ledgerId).notifier)
                    .redo()
                : null,
          ),
          PopupMenuButton<String>(
            onSelected: (value) => _handleMenuAction(value, context),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'add_column',
                child: ListTile(
                  leading: Icon(Icons.view_column_outlined),
                  title: Text('Add Column'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'toggle_row_totals',
                child: ListTile(
                  leading: Icon(Icons.functions),
                  title: Text('Toggle Row Totals'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export_csv',
                child: ListTile(
                  leading: Icon(Icons.download),
                  title: Text('Export CSV'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'import_csv',
                child: ListTile(
                  leading: Icon(Icons.upload),
                  title: Text('Import CSV'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.grid_on), text: 'Data'),
            Tab(icon: Icon(Icons.bar_chart), text: 'Charts'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Data tab
          columnsAsync.when(
            data: (columns) => rowsAsync.when(
              data: (rows) => SpreadsheetGrid(
                ledgerId: widget.ledgerId,
                columns: columns,
                rows: rows,
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
          ),
          // Charts tab
          ChartPanel(ledgerId: widget.ledgerId),
        ],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton(
              onPressed: () => _addRow(),
              tooltip: 'Add Row',
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  void _addRow() async {
    final actions = ref.read(ledgerActionsProvider);
    await actions.addRow(widget.ledgerId);
  }

  void _handleMenuAction(String action, BuildContext context) async {
    final actions = ref.read(ledgerActionsProvider);
    switch (action) {
      case 'add_column':
        final result = await showDialog<AddColumnResult>(
          context: context,
          builder: (context) => const AddColumnDialog(),
        );
        if (result != null) {
          await actions.addColumn(
            widget.ledgerId,
            name: result.name,
            type: result.type,
            categoryOptions: result.categoryOptions,
          );
        }
        break;
      case 'toggle_row_totals':
        final ledgers = ref.read(allLedgersProvider).value ?? [];
        final ledger =
            ledgers.where((l) => l.id == widget.ledgerId).firstOrNull;
        if (ledger != null) {
          await actions.toggleRowTotals(
              widget.ledgerId, !ledger.showRowTotals);
        }
        break;
      case 'export_csv':
        await _exportCsv(context);
        break;
      case 'import_csv':
        await _importCsv(context);
        break;
    }
  }

  Future<void> _exportCsv(BuildContext context) async {
    try {
      final repo = ref.read(ledgerRepositoryProvider);
      final ledger = await repo.getLedgerById(widget.ledgerId);
      final csvString = CsvUtils.exportToCsv(ledger);

      await Clipboard.setData(ClipboardData(text: csvString));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CSV copied to clipboard')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _importCsv(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (context) => CsvImportDialog(ledgerId: widget.ledgerId),
    );
  }
}
