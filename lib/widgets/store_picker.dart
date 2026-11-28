import 'dart:async';

import 'package:flutter/material.dart';
import 'package:whats_in_store_app/controllers/store_controller.dart';
import 'package:whats_in_store_app/models/store.dart';
import 'package:whats_in_store_app/utils/text.dart';

/// A form field that picks an existing store or adds a new one.
class StorePicker extends FormField<Store> {
  StorePicker({
    super.key,
    super.initialValue,
    super.enabled,
    ValueChanged<Store>? onChanged,
  }) : super(
         validator: (store) => store == null ? 'Store is required' : null,
         builder: (field) {
           final context = field.context;
           return InkWell(
             onTap:
                 field.widget.enabled
                     ? () async {
                       final store = await showDialog<Store>(
                         context: context,
                         builder: (_) => const _StoreSearchDialog(),
                       );
                       if (store != null) {
                         field.didChange(store);
                         onChanged?.call(store);
                       }
                     }
                     : null,
             child: InputDecorator(
               isEmpty: field.value == null,
               decoration: InputDecoration(
                 labelText: 'Store',
                 errorText: field.errorText,
                 enabled: field.widget.enabled,
                 suffixIcon:
                     field.widget.enabled ? const Icon(Icons.storefront) : null,
               ),
               child: Text(field.value?.label ?? ''),
             ),
           );
         },
       );
}

class _StoreSearchDialog extends StatefulWidget {
  const _StoreSearchDialog();

  @override
  State<_StoreSearchDialog> createState() => _StoreSearchDialogState();
}

class _StoreSearchDialogState extends State<_StoreSearchDialog> {
  final _queryController = TextEditingController();
  Timer? _debounce;
  List<Store> _stores = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _search);
  }

  Future<void> _search() async {
    final query = _queryController.text;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stores = await StoreController.instance.search(query);
      if (mounted && query == _queryController.text) {
        setState(() => _stores = stores);
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load stores: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addStore() async {
    final store = await showDialog<Store>(
      context: context,
      builder: (_) => _AddStoreDialog(initialName: _queryController.text),
    );
    if (store != null && mounted) Navigator.of(context).pop(store);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Choose a store'),
      content: SizedBox(
        width: 400,
        height: 400,
        child: Column(
          children: [
            TextField(
              controller: _queryController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Search by store name or city',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: _onQueryChanged,
            ),
            const SizedBox(height: 8),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            Expanded(
              child:
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _stores.isEmpty
                      ? const Center(child: Text('No stores found'))
                      : ListView.builder(
                        itemCount: _stores.length,
                        itemBuilder: (context, i) {
                          final store = _stores[i];
                          return ListTile(
                            title: Text(store.name),
                            subtitle: Text(
                              [
                                if (store.address != null) store.address!,
                                store.city,
                              ].join(', '),
                            ),
                            trailing:
                                store.isClaimed
                                    ? const Icon(Icons.verified, size: 18)
                                    : null,
                            onTap: () => Navigator.of(context).pop(store),
                          );
                        },
                      ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _addStore, child: const Text('Add a new store')),
      ],
    );
  }
}

class _AddStoreDialog extends StatefulWidget {
  final String initialName;

  const _AddStoreDialog({required this.initialName});

  @override
  State<_AddStoreDialog> createState() => _AddStoreDialogState();
}

class _AddStoreDialogState extends State<_AddStoreDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: cleanText(widget.initialName),
  );
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final store = await StoreController.instance.create(
        name: _nameController.text,
        address: _addressController.text,
        city: _cityController.text,
      );
      if (mounted) Navigator.of(context).pop(store);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not add store: $e';
        });
      }
    }
  }

  String? _required(String? v, String what) =>
      cleanText(v).isEmpty ? '$what is required' : null;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add a store'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Store name'),
              maxLength: 120,
              validator: (v) => _required(v, 'Store name'),
            ),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Street address (optional)',
              ),
            ),
            TextFormField(
              controller: _cityController,
              decoration: const InputDecoration(labelText: 'City'),
              validator: (v) => _required(v, 'City'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: const Text('Add store'),
        ),
      ],
    );
  }
}
