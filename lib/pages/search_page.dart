import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/pages/create_product.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/results_layout.dart';
import 'package:whats_in_store_app/widgets/product_tile.dart';

const _gap = 12.0;

/// Browse products: search at the top, then filters, then the results as a
/// list or a grid. Everything shows until a search or filter narrows it.
class SearchPage extends StatefulWidget {
  /// Off in the tab bar, which has its own add button.
  final bool showAddButton;

  const SearchPage({this.showAddButton = true, super.key});

  static const routeName = 'search';

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  /// Long enough that typing a word is one search, not one per letter.
  static const _typingPause = Duration(milliseconds: 350);

  final _term = TextEditingController();
  ProductQuery _query = const ProductQuery();
  Timer? _typing;

  /// Hides whatever the last visit found until this visit's results arrive.
  bool _fresh = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
      _loadMyRequests();
    });
  }

  @override
  void dispose() {
    _typing?.cancel();
    _term.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _typing?.cancel();
    await context.read<ProductProvider>().fetchProducts(_query);
    if (mounted && !_fresh) setState(() => _fresh = true);
  }

  /// So products this person asked about are marked as theirs, even if a
  /// request was answered since the home page loaded.
  Future<void> _loadMyRequests() async {
    final requests = context.read<RequestProvider>();
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) await requests.refresh(userId);
    } catch (_) {
      // Not critical: they'd show as someone else's until the next visit.
    }
  }

  void _search(ProductQuery query) {
    setState(() => _query = query);
    _load();
  }

  void _onTyped(String text) {
    setState(() => _query = _query.copyWith(term: text));
    _typing?.cancel();
    _typing = Timer(_typingPause, _load);
  }

  void _clearTerm() {
    _term.clear();
    _search(_query.copyWith(term: ''));
  }

  void _clearAll() {
    _term.clear();
    _search(ProductQuery(sort: _query.sort));
  }

  void _addProduct() {
    context.read<ProductProvider>().clearProduct();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CreateProduct()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final loading = provider.isLoading || !_fresh;
    final results = _fresh ? provider.products : const <ProductListing>[];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: Navigator.canPop(context) ? 0 : _gap,
        shape: const Border(),
        title: Padding(
          padding: EdgeInsets.only(right: Navigator.canPop(context) ? _gap : 0),
          child: _searchField(),
        ),
      ),
      floatingActionButton:
          widget.showAddButton
              ? FloatingActionButton(
                onPressed: _addProduct,
                tooltip: 'Add product',
                child: const Icon(Icons.add),
              )
              : null,
      body: Column(
        children: [
          _filters(),
          // Reserves its space so results don't jump when a search starts.
          SizedBox(
            height: 2,
            child:
                loading && results.isNotEmpty
                    ? const LinearProgressIndicator(minHeight: 2)
                    : null,
          ),
          Expanded(child: _body(provider, results, loading: loading)),
        ],
      ),
    );
  }

  Widget _searchField() => TextField(
    key: const ValueKey('search'),
    controller: _term,
    textInputAction: TextInputAction.search,
    onChanged: _onTyped,
    onSubmitted: (_) => _load(),
    decoration: InputDecoration(
      hintText: 'Product, brand, store or city',
      hintStyle: const TextStyle(color: AppColors.muted),
      isDense: true,
      prefixIcon: const Icon(Icons.search, color: AppColors.muted),
      suffixIcon:
          _query.term.isEmpty
              ? null
              : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close, size: 20),
                onPressed: _clearTerm,
              ),
    ),
  );

  Widget _filters() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: _gap),
    child: Row(
      spacing: 8,
      children: [
        PopupMenuButton<SearchSort>(
          tooltip: 'Sort',
          initialValue: _query.sort,
          onSelected: (sort) => _search(_query.copyWith(sort: sort)),
          itemBuilder:
              (_) => [
                for (final sort in SearchSort.values)
                  PopupMenuItem(value: sort, child: Text(sort.label)),
              ],
          child: Chip(
            avatar: const Icon(Icons.swap_vert, color: AppColors.ink),
            label: Text(_query.sort.label),
          ),
        ),
        FilterChip(
          label: const Text('In stock'),
          selected: _query.inStockOnly,
          onSelected: (on) => _search(_query.copyWith(inStockOnly: on)),
        ),
        FilterChip(
          avatar: const Icon(Icons.query_stats, color: AppColors.ink),
          label: const Text('Requested'),
          selected: _query.requestedOnly,
          onSelected: (on) => _search(_query.copyWith(requestedOnly: on)),
        ),
      ],
    ),
  );

  Widget _body(
    ProductProvider provider,
    List<ProductListing> results, {
    required bool loading,
  }) {
    if (results.isNotEmpty) return _Results(results);
    if (loading) return const Center(child: CircularProgressIndicator());
    if (provider.error case final error?) {
      return _Message(
        error,
        actions: [
          ElevatedButton(onPressed: _load, child: const Text('Try again')),
        ],
      );
    }
    return _Message(
      _query.isNarrowed ? 'Nothing matches that yet' : 'No products yet',
      actions: [
        ElevatedButton(
          onPressed: _addProduct,
          child: const Text('Add product'),
        ),
        if (_query.isNarrowed)
          TextButton(
            onPressed: _clearAll,
            child: const Text('Clear search and filters'),
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  final List<Widget> actions;

  const _Message(this.text, {required this.actions});

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        spacing: 12,
        children: [Text(text, textAlign: TextAlign.center), ...actions],
      ),
    ),
  );
}

/// The matches, as a list or a grid, with a switch between the two.
class _Results extends StatelessWidget {
  final List<ProductListing> results;

  const _Results(this.results);

  /// Room at the bottom so the add button never covers the last card.
  static const _padding = EdgeInsets.fromLTRB(_gap, 4, _gap, 88);

  @override
  Widget build(BuildContext context) {
    final count = results.length;
    final mine = {
      for (final r in context.watch<RequestProvider>().userRequests)
        if (r.request.isOpen) r.listing.key,
    };
    return ValueListenableBuilder(
      valueListenable: resultsLayout,
      builder:
          (context, layout, _) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(_gap + 4, 2, _gap, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$count ${count == 1 ? 'result' : 'results'}',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ),
                    SegmentedButton<ResultsLayout>(
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: AppColors.muted,
                        selectedBackgroundColor: AppColors.primaryWash,
                        selectedForegroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.line),
                      ),
                      segments: const [
                        ButtonSegment(
                          value: ResultsLayout.list,
                          tooltip: 'List',
                          icon: Icon(Icons.view_list_rounded),
                        ),
                        ButtonSegment(
                          value: ResultsLayout.grid,
                          tooltip: 'Grid',
                          icon: Icon(Icons.grid_view_rounded),
                        ),
                      ],
                      selected: {layout},
                      onSelectionChanged: (s) => resultsLayout.choose(s.first),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: switch (layout) {
                  ResultsLayout.list => _list(mine),
                  ResultsLayout.grid => _grid(mine),
                },
              ),
            ],
          ),
    );
  }

  Widget _list(Set<String> mine) => ListView.separated(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    padding: _padding,
    itemCount: results.length,
    separatorBuilder: (_, _) => const SizedBox(height: 10),
    itemBuilder:
        (_, i) => ProductTile(
          listing: results[i],
          requestedByMe: mine.contains(results[i].key),
        ),
  );

  Widget _grid(Set<String> mine) => LayoutBuilder(
    builder: (context, box) {
      // Two columns on a phone, more on wider screens.
      final inner = box.maxWidth - 2 * _gap;
      final columns = (inner / 260).ceil().clamp(2, 6);
      final width = (inner - _gap * (columns - 1)) / columns;
      return GridView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: _padding,
        itemCount: results.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: _gap,
          mainAxisSpacing: _gap,
          mainAxisExtent: ProductGridTile.heightFor(context, width),
        ),
        itemBuilder:
            (_, i) => ProductGridTile(
              listing: results[i],
              requestedByMe: mine.contains(results[i].key),
            ),
      );
    },
  );
}
