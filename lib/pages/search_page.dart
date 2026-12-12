import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/pages/create_product.dart';
import 'package:whats_in_store_app/providers/location_provider.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/results_layout.dart';
import 'package:whats_in_store_app/utils/geo.dart';
import 'package:whats_in_store_app/widgets/location_sheet.dart';
import 'package:whats_in_store_app/widgets/product_tile.dart';
import 'package:whats_in_store_app/widgets/results_map.dart';

const _gap = 12.0;

/// Browse products: search at the top, then filters, then the results as a
/// list or a grid. Everything shows until a search or filter narrows it.
class SearchPage extends StatefulWidget {
  /// Off in the tab bar, which has its own add button.
  final bool showAddButton;

  /// Searches to run when asked from elsewhere (Home's "near you" counts).
  final ValueNotifier<ProductQuery?>? requests;

  const SearchPage({this.showAddButton = true, this.requests, super.key});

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

  late final LocationProvider _location = context.read<LocationProvider>();
  Area? _area;

  @override
  void initState() {
    super.initState();
    _area = _location.area;
    _location.addListener(_onLocation);
    widget.requests?.addListener(_onRequest);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_onRequest()) _load();
      _loadMyRequests();
    });
  }

  @override
  void dispose() {
    _location.removeListener(_onLocation);
    widget.requests?.removeListener(_onRequest);
    _typing?.cancel();
    _term.dispose();
    super.dispose();
  }

  /// Searches again when the place or distance changes.
  void _onLocation() {
    final area = _location.area;
    if (area == _area) return;
    _area = area;
    if (area == null && _query.sort == SearchSort.nearest) {
      _query = _query.copyWith(sort: SearchSort.lastUpdated);
    }
    _load();
  }

  /// Applies a search asked for elsewhere. Returns whether there was one.
  bool _onRequest() {
    final request = widget.requests?.value;
    if (request == null) return false;
    widget.requests!.value = null;
    _term.text = request.term;
    _search(request);
    return true;
  }

  /// The search as run: [_query] within the chosen place.
  ProductQuery get _effective => _query.copyWith(area: () => _location.area);

  Future<void> _load() async {
    _typing?.cancel();
    await context.read<ProductProvider>().fetchProducts(_effective);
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

  /// The on/off filters, for the Filters sheet and the chips under the bar.
  List<_Filter> get _active => [
    if (_query.inStockOnly)
      _Filter('In stock', () => _query.copyWith(inStockOnly: false)),
    if (_query.requestedOnly)
      _Filter('Requested', () => _query.copyWith(requestedOnly: false)),
    if (_query.reportedWithin != null)
      _Filter(
        'Reported this week',
        () => _query.copyWith(reportedWithin: () => null),
      ),
    if (_query.maxPrice case final max?)
      _Filter(
        'Under \$${max.toStringAsFixed(0)}',
        () => _query.copyWith(maxPrice: () => null),
      ),
    for (final category in _query.categories)
      _Filter(
        category,
        () => _query.copyWith(
          categories: {..._query.categories}..remove(category),
        ),
      ),
  ];

  static const _priceLimits = [10.0, 25.0, 50.0, 100.0];

  /// Loaded once, the first time Filters opens.
  Future<List<String>>? _categories;

  Widget _filters() {
    final active = _active;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Three chips that fit on a phone; they scroll if text is large.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                const LocationChip(),
                PopupMenuButton<SearchSort>(
                  tooltip: 'Sort',
                  initialValue: _query.sort,
                  onSelected: (sort) => _search(_query.copyWith(sort: sort)),
                  itemBuilder:
                      (_) => [
                        for (final sort in SearchSort.values)
                          if (sort != SearchSort.nearest ||
                              _location.area != null)
                            PopupMenuItem(value: sort, child: Text(sort.label)),
                      ],
                  child: Chip(
                    avatar: const Icon(Icons.swap_vert, color: AppColors.ink),
                    label: Text('Sort: ${_query.sort.label}'),
                  ),
                ),
                ActionChip(
                  key: const ValueKey('filters'),
                  avatar: const Icon(Icons.tune, color: AppColors.ink),
                  label: Text(
                    active.isEmpty ? 'Filters' : 'Filters · ${active.length}',
                  ),
                  backgroundColor:
                      active.isEmpty ? null : AppColors.primaryWash,
                  onPressed: _openFilters,
                ),
              ],
            ),
          ),
          if (active.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final filter in active)
                    InputChip(
                      label: Text(filter.label),
                      visualDensity: VisualDensity.compact,
                      deleteButtonTooltipMessage: 'Remove ${filter.label}',
                      onDeleted: () => _search(filter.without()),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _openFilters() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.canvas,
    builder:
        (sheetContext) => StatefulBuilder(
          builder: (sheetContext, setSheet) {
            void set(ProductQuery query) {
              _search(query);
              setSheet(() {});
            }

            final location = sheetContext.watch<LocationProvider>();
            final text = Theme.of(sheetContext).textTheme;
            _categories ??= context.read<ProductProvider>().categories();
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Filters', style: text.titleLarge),
                    const SizedBox(height: 14),
                    Text('Show only', style: text.titleSmall),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilterChip(
                          label: const Text('In stock'),
                          selected: _query.inStockOnly,
                          onSelected:
                              (on) => set(_query.copyWith(inStockOnly: on)),
                        ),
                        FilterChip(
                          label: const Text('Requested'),
                          selected: _query.requestedOnly,
                          onSelected:
                              (on) => set(_query.copyWith(requestedOnly: on)),
                        ),
                        FilterChip(
                          label: const Text('Reported this week'),
                          selected: _query.reportedWithin != null,
                          onSelected:
                              (on) => set(
                                _query.copyWith(
                                  reportedWithin:
                                      () => on ? ProductQuery.recent : null,
                                ),
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text('Price', style: text.titleSmall),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final max in _priceLimits)
                          ChoiceChip(
                            label: Text('Under \$${max.toStringAsFixed(0)}'),
                            selected: _query.maxPrice == max,
                            onSelected:
                                (on) => set(
                                  _query.copyWith(
                                    maxPrice: () => on ? max : null,
                                  ),
                                ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text('Category', style: text.titleSmall),
                    const SizedBox(height: 6),
                    FutureBuilder(
                      future: _categories,
                      builder: (context, snap) {
                        final categories =
                            {...?snap.data, ..._query.categories}.toList()
                              ..sort();
                        if (snap.connectionState != ConnectionState.done &&
                            categories.isEmpty) {
                          return const LinearProgressIndicator();
                        }
                        if (categories.isEmpty) {
                          return Text(
                            snap.hasError
                                ? "Couldn't load categories."
                                : 'No categories yet.',
                            style: text.bodyMedium?.copyWith(
                              color: AppColors.muted,
                            ),
                          );
                        }
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final category in categories)
                              FilterChip(
                                label: Text(category),
                                selected: _query.categories.contains(category),
                                onSelected:
                                    (on) => set(
                                      _query.copyWith(
                                        categories:
                                            on
                                                ? {
                                                  ..._query.categories,
                                                  category,
                                                }
                                                : ({..._query.categories}
                                                  ..remove(category)),
                                      ),
                                    ),
                              ),
                          ],
                        );
                      },
                    ),
                    if (location.area != null) ...[
                      const SizedBox(height: 18),
                      Text(
                        location.mode == LocationMode.city
                            ? 'Distance from ${location.cityName}'
                            : 'Distance from you',
                        style: text.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final km in LocationProvider.radiusChoices)
                            ChoiceChip(
                              label: Text('Within ${formatDistance(km)}'),
                              selected: location.radiusKm == km,
                              onSelected: (_) => location.setRadius(km),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    // Side by side, or stacked when the text is large.
                    OverflowBar(
                      alignment: MainAxisAlignment.spaceBetween,
                      overflowAlignment: OverflowBarAlignment.end,
                      spacing: 8,
                      children: [
                        if (_active.isNotEmpty)
                          TextButton(
                            onPressed:
                                () => set(
                                  ProductQuery(
                                    term: _query.term,
                                    sort: _query.sort,
                                  ),
                                ),
                            child: const Text('Clear all'),
                          ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          child: const Text('Show results'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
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
      _query.isNarrowed
          ? 'Nothing matches that yet'
          : _location.area != null
          ? 'Nothing near ${_location.mode == LocationMode.city ? _location.cityName : 'you'} yet'
          : 'No products yet',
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
        if (_location.area != null)
          TextButton(
            onPressed: () => showLocationSheet(context),
            child: const Text('Search somewhere else'),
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
    final here = context.watch<LocationProvider>().point;
    double? km(ProductListing l) =>
        here == null || l.storePoint == null ? null : l.storePoint!.kmTo(here);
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
                        ButtonSegment(
                          value: ResultsLayout.map,
                          tooltip: 'Map',
                          icon: Icon(Icons.map_outlined),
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
                  ResultsLayout.list => _list(mine, km),
                  ResultsLayout.grid => _grid(mine, km),
                  ResultsLayout.map => ResultsMap(
                    results: results,
                    here: here,
                    mine: mine,
                  ),
                },
              ),
            ],
          ),
    );
  }

  Widget _list(Set<String> mine, double? Function(ProductListing) km) =>
      ListView.separated(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: _padding,
        itemCount: results.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder:
            (_, i) => ProductTile(
              listing: results[i],
              requestedByMe: mine.contains(results[i].key),
              distanceKm: km(results[i]),
            ),
      );

  Widget _grid(Set<String> mine, double? Function(ProductListing) km) =>
      LayoutBuilder(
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
                  distanceKm: km(results[i]),
                ),
          );
        },
      );
}

/// An on/off filter that's switched on, and the search without it.
class _Filter {
  final String label;
  final ProductQuery Function() without;

  const _Filter(this.label, this.without);
}
