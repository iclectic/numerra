import 'package:flutter/material.dart';

import '../../../core/models/models.dart';

class AddColumnResult {
  final String name;
  final ColumnType type;
  final List<String> categoryOptions;

  const AddColumnResult({
    required this.name,
    required this.type,
    this.categoryOptions = const [],
  });
}

class AddColumnDialog extends StatefulWidget {
  const AddColumnDialog({super.key});

  @override
  State<AddColumnDialog> createState() => _AddColumnDialogState();
}

class _AddColumnDialogState extends State<AddColumnDialog> {
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  ColumnType _selectedType = ColumnType.text;
  final List<String> _categoryOptions = [];

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Column'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Column Name',
                  hintText: 'e.g. Notes, Tax, etc.',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a column name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<ColumnType>(
                initialValue: _selectedType,
                decoration: const InputDecoration(
                  labelText: 'Column Type',
                ),
                items: ColumnType.values
                    .map((type) => DropdownMenuItem(
                          value: type,
                          child: Text(type.displayName),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedType = value);
                  }
                },
              ),
              if (_selectedType == ColumnType.category) ...[
                const SizedBox(height: 16),
                const Text('Category Options',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _categoryController,
                        decoration: const InputDecoration(
                          hintText: 'Add category...',
                          isDense: true,
                        ),
                        onSubmitted: (_) => _addCategory(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: _addCategory,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: _categoryOptions
                      .map((opt) => Chip(
                            label: Text(opt, style: const TextStyle(fontSize: 12)),
                            onDeleted: () {
                              setState(() => _categoryOptions.remove(opt));
                            },
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ))
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }

  void _addCategory() {
    final text = _categoryController.text.trim();
    if (text.isNotEmpty && !_categoryOptions.contains(text)) {
      setState(() {
        _categoryOptions.add(text);
        _categoryController.clear();
      });
    }
  }

  void _submit() {
    if (_formKey.currentState?.validate() == true) {
      Navigator.of(context).pop(AddColumnResult(
        name: _nameController.text.trim(),
        type: _selectedType,
        categoryOptions: _categoryOptions,
      ));
    }
  }
}
