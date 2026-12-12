import 'dart:async';

import 'package:flutter/material.dart';
import 'package:whats_in_store_app/controllers/store_controller.dart';
import 'package:whats_in_store_app/models/store.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/providers/location_provider.dart';
import 'package:whats_in_store_app/utils/geo.dart';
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
      final stores = await StoreController.instance.search(
        query,
        near: context.read<LocationProvider>().point,
      );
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
    final here = context.watch<LocationProvider>().point;
    return AlertDialog(
      title: Text(here == null ? 'Choose a store' : 'Choose a store nearby'),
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
                          final km =
                              here == null || store.point == null
                                  ? null
                                  : store.point!.kmTo(here);
                          return ListTile(
                            title: Text(store.name),
                            subtitle: Text(
                              [
                                if (store.address != null) store.address!,
                                store.city,
                                if (km != null) formatDistance(km),
                              ].join(' · '),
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
  late final _cityController = TextEditingController(
    text:
        context.read<LocationProvider>().mode == LocationMode.city
            ? context.read<LocationProvider>().cityName
            : null,
  );

  /// Pin the new store where the person is standing (phone location only:
  /// a city's centre isn't the store's spot).
  late bool _pinHere =
      context.read<LocationProvider>().mode == LocationMode.device;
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
        at: _pinHere ? context.read<LocationProvider>().point : null,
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
            if (context.watch<LocationProvider>().mode == LocationMode.device)
              SwitchListTile(
                key: const ValueKey('pin_here'),
                contentPadding: EdgeInsets.zero,
                value: _pinHere,
                onChanged: (v) => setState(() => _pinHere = v),
                title: const Text("I'm at this store"),
                subtitle: const Text('Puts it on the map where you are now'),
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
