import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../../../core/utils/csv_utils.dart';

class CsvImportDialog extends ConsumerStatefulWidget {
  final String ledgerId;

  const CsvImportDialog({super.key, required this.ledgerId});

  @override
  ConsumerState<CsvImportDialog> createState() => _CsvImportDialogState();
}

class _CsvImportDialogState extends ConsumerState<CsvImportDialog> {
  final _csvController = TextEditingController();
  ImportResult? _parseResult;
  String? _error;
  bool _importing = false;

  // Column mapping: CSV column index -> ledger column id (or 'new:type:name')
  final Map<int, String> _columnMapping = {};

  @override
  void dispose() {
    _csvController.dispose();
    super.dispose();
  }

  void _parseCsv() {
    final text = _csvController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _parseResult = null;
        _error = 'Please paste CSV data';
      });
      return;
    }

    try {
      final result = CsvUtils.importFromCsv(text);
      if (result.headers.isEmpty) {
        setState(() {
          _parseResult = null;
          _error = 'No headers found in CSV';
        });
        return;
      }
      setState(() {
        _parseResult = result;
        _error = null;
        _columnMapping.clear();
      });
    } catch (e) {
      setState(() {
        _parseResult = null;
        _error = 'Failed to parse CSV: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final columnsAsync = ref.watch(ledgerColumnsProvider(widget.ledgerId));
    final ledgerColumns = columnsAsync.value ?? [];

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Import CSV',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 16),

              // CSV input area
              Flexible(
                child: TextField(
                  controller: _csvController,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText:
                        'Paste CSV data here...\n\nExample:\nDate,Description,Category,Amount\n2024-01-01,Coffee,Food,-4.50',
                    border: OutlineInputBorder(),
                  ),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  FilledButton.tonal(
                    onPressed: _parseCsv,
                    child: const Text('Parse CSV'),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () async {
                      final data = await Clipboard.getData('text/plain');
                      if (data?.text != null) {
                        _csvController.text = data!.text!;
                        _parseCsv();
                      }
                    },
                    icon: const Icon(Icons.paste, size: 16),
                    label: const Text('Paste'),
                  ),
                ],
              ),

              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: colorScheme.error)),
              ],

              // Preview and column mapping
              if (_parseResult != null) ...[
                const SizedBox(height: 16),
                Text(
                  'Found ${_parseResult!.headers.length} columns, ${_parseResult!.rows.length} rows',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                const Text('Map CSV columns to ledger columns:',
                    style: TextStyle(fontSize: 13)),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _parseResult!.headers.length,
                    itemBuilder: (context, index) {
                      final header = _parseResult!.headers[index];
                      final inferredType = _parseResult!.inferredTypes[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                '$header (${inferredType.displayName})',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            const Icon(Icons.arrow_forward, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 3,
                              child: DropdownButton<String>(
                                value: _columnMapping[index],
                                isExpanded: true,
                                isDense: true,
                                hint: const Text('Select column...',
                                    style: TextStyle(fontSize: 13)),
                                items: [
                                  const DropdownMenuItem(
                                    value: 'skip',
                                    child: Text('(Skip)',
                                        style: TextStyle(
                                            fontSize: 13,
                                            fontStyle: FontStyle.italic)),
                                  ),
                                  ...ledgerColumns.map((col) =>
                                      DropdownMenuItem(
                                        value: col.id,
                                        child: Text(col.name,
                                            style: const TextStyle(fontSize: 13)),
                                      )),
                                  DropdownMenuItem(
                                    value: 'new:${inferredType.name}:$header',
                                    child: Text('+ New "$header"',
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: colorScheme.primary)),
                                  ),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    if (value != null) {
                                      _columnMapping[index] = value;
                                    }
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _parseResult != null && !_importing
                        ? _import
                        : null,
                    child: _importing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Import'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _import() async {
    if (_parseResult == null) return;

    setState(() => _importing = true);

    try {
      final actions = ref.read(ledgerActionsProvider);
      final repo = ref.read(ledgerRepositoryProvider);
      // Create new columns if needed
      final resolvedMapping = <int, String>{};
      for (final entry in _columnMapping.entries) {
        final csvIndex = entry.key;
        final target = entry.value;

        if (target == 'skip') continue;

        if (target.startsWith('new:')) {
          final parts = target.split(':');
          final typeStr = parts[1];
          final name = parts.sublist(2).join(':');
          final newCol = await actions.addColumn(
            widget.ledgerId,
            name: name,
            type: ColumnType.fromString(typeStr),
          );
          resolvedMapping[csvIndex] = newCol.id;
        } else {
          resolvedMapping[csvIndex] = target;
        }
      }

      // Build row data
      final rowValues = <Map<String, dynamic>>[];
      for (final csvRow in _parseResult!.rows) {
        final cellValues = <String, dynamic>{};
        for (final entry in resolvedMapping.entries) {
          final csvIndex = entry.key;
          final colId = entry.value;
          if (csvIndex < csvRow.length) {
            cellValues[colId] = csvRow[csvIndex];
          }
        }
        rowValues.add(cellValues);
      }

      await repo.importRows(widget.ledgerId, [], rowValues);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Imported ${rowValues.length} rows successfully')),
        );
      }
    } catch (e) {
      setState(() {
        _importing = false;
        _error = 'Import failed: $e';
      });
    }
  }
}
