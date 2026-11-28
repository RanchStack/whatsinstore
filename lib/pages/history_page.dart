import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/models/product_edit.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/utils/dates.dart';

/// Every change made to the open product, newest first, with "Restore".
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  static const routeName = 'history';

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<ProductEdit>? _edits;
  bool _canEdit = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final listing = context.read<ProductProvider>().product;
    if (listing == null) return;
    try {
      final controller = ProductController.instance;
      final results = await Future.wait([
        controller.history(listing.productId),
        controller.canEditDirectly(listing),
      ]);
      if (!mounted) return;
      setState(() {
        _edits = results[0] as List<ProductEdit>;
        _canEdit = results[1] as bool;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load history: $e');
    }
  }

  String _variantLabel(ProductEdit edit) {
    if (!edit.isVariant) return '';
    final variants = context.read<ProductProvider>().variants;
    final match = variants.where((v) => v.variantId == edit.variantId);
    return match.isEmpty ? ' (a size/flavor)' : ' (${match.first.label})';
  }

  String _title(ProductEdit edit) {
    final who = edit.editorName ?? 'Someone';
    if (edit.isCreate) {
      return edit.isVariant
          ? '$who added a size/flavor${_variantLabel(edit)}'
          : '$who added this product';
    }
    return '$who changed${_variantLabel(edit)}';
  }

  Future<void> _restore(ProductEdit edit) async {
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Restore these values?'),
            content: Text(
              edit.oldValues.keys
                  .map(
                    (k) =>
                        '${ProductEdit.fieldLabel(k)}: ${ProductEdit.formatValue(k, edit.oldValues[k])}',
                  )
                  .join('\n'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Restore'),
              ),
            ],
          ),
    );
    if (ok != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final products = context.read<ProductProvider>();
    try {
      await ProductController.instance.restore(edit);
      await products.refreshSelected();
      messenger.showSnackBar(const SnackBar(content: Text('Restored')));
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not restore: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final listing = context.watch<ProductProvider>().product;
    final edits = _edits;

    return Scaffold(
      appBar: AppBar(
        title: Text(listing == null ? 'History' : 'History: ${listing.name}'),
      ),
      body:
          _error != null
              ? Center(child: Text(_error!))
              : edits == null
              ? const Center(child: CircularProgressIndicator())
              : edits.isEmpty
              ? const Center(child: Text('No changes yet'))
              : ListView.separated(
                padding: const EdgeInsets.all(8),
                itemCount: edits.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final edit = edits[i];
                  return ListTile(
                    title: Text(_title(edit)),
                    subtitle: Text(
                      [...edit.describe(), timeAgo(edit.createdAt)].join('\n'),
                    ),
                    isThreeLine: edit.describe().length > 1,
                    trailing:
                        _canEdit && edit.canRestore
                            ? TextButton(
                              onPressed: () => _restore(edit),
                              child: const Text('Restore'),
                            )
                            : null,
                  );
                },
              ),
    );
  }
}
