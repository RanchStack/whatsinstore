import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/search_page.dart';
import 'package:whats_in_store_app/providers/location_provider.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/utils/geo.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/results_layout.dart';
import 'package:whats_in_store_app/widgets/product_tile.dart';

import 'fixtures.dart';
import 'location_fakes.dart';

class _FakeRequests extends RequestProvider {
  final List<ListingRequest> mine;
  _FakeRequests(this.mine);

  @override
  List<ListingRequest> get userRequests => mine;
}

/// Records searches and answers with [found].
class _FakeProvider extends ProductProvider {
  List<ProductListing> found;
  final searches = <ProductQuery>[];
  _FakeProvider(this.found);

  @override
  List<ProductListing> get products => found;

  @override
  Future<void> fetchProducts(ProductQuery query) async {
    searches.add(query);
    notifyListeners();
  }

  @override
  Future<List<String>> categories() async => ['Bakery', 'Toys'];
}

void main() {
  late _FakeProvider provider;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resultsLayout.load();
    provider = _FakeProvider([
      honeyListing(),
      honeyListing(name: 'Sourdough loaf'),
    ]);
  });

  Future<void> open(
    WidgetTester tester, {
    List<ListingRequest> mine = const [],
    LocationProvider? location,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ProductProvider>.value(value: provider),
          ChangeNotifierProvider<RequestProvider>(
            create: (_) => _FakeRequests(mine),
          ),
          ChangeNotifierProvider<LocationProvider>.value(
            value: location ?? LocationProvider(locator: FakeLocator()),
          ),
        ],
        child: MaterialApp(theme: buildTheme(), home: const SearchPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('opens with everything, newest first', (tester) async {
    await open(tester);
    expect(provider.searches.single.term, '');
    expect(provider.searches.single.isNarrowed, isFalse);
    expect(provider.searches.single.sort, SearchSort.lastUpdated);
    expect(find.text('2 results'), findsOneWidget);
    expect(find.text('Sourdough loaf'), findsOneWidget);
  });

  testWidgets('searches once typing pauses, and can be cleared', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(find.byKey(const ValueKey('search')), 'hon');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byKey(const ValueKey('search')), 'honey');
    expect(provider.searches, hasLength(1));
    await tester.pump(const Duration(milliseconds: 400));
    expect(provider.searches, hasLength(2));
    expect(provider.searches.last.term, 'honey');

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(provider.searches.last.term, '');
  });

  testWidgets('filters and sorting combine with the search', (tester) async {
    await open(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('filters')));
    await tester.tap(find.byKey(const ValueKey('filters')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('In stock').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Requested').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show results'));
    await tester.pumpAndSettle();
    expect(find.text('Filters · 2'), findsOneWidget);

    await tester.tap(find.text('Sort: Newest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Most requested'));
    await tester.pumpAndSettle();
    final last = provider.searches.last;
    expect(
      (last.inStockOnly, last.requestedOnly, last.sort),
      (true, true, SearchSort.mostRequested),
    );

    // Each chosen filter shows under the bar and can be removed there.
    await tester.tap(find.byTooltip('Remove In stock'));
    await tester.pumpAndSettle();
    expect(provider.searches.last.inStockOnly, isFalse);
    expect(provider.searches.last.requestedOnly, isTrue);
    expect(find.text('Filters · 1'), findsOneWidget);
  });

  testWidgets('switches to a grid and remembers it', (tester) async {
    await open(tester);
    expect(find.byType(ProductTile), findsNWidgets(2));
    await tester.tap(find.byIcon(Icons.grid_view_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(ProductTile), findsNothing);
    expect(find.byType(ProductGridTile), findsNWidgets(2));

    final nextLaunch = ResultsLayoutChoice();
    await nextLaunch.load();
    expect(nextLaunch.value, ResultsLayout.grid);
  });

  testWidgets('knows which requests are yours', (tester) async {
    provider.found = [honeyListing()];
    await open(tester);
    expect(find.byTooltip('Stock check requested'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await open(
      tester,
      mine: [ListingRequest(listing: honeyListing(), request: honeyRequest())],
    );
    expect(find.byTooltip('You asked for a stock check'), findsOneWidget);

    // An answered request isn't waiting any more.
    await tester.pumpWidget(const SizedBox());
    await open(
      tester,
      mine: [
        ListingRequest(
          listing: honeyListing(),
          request: honeyRequest(status: RequestStatus.answered),
        ),
      ],
    );
    expect(find.byTooltip('Stock check requested'), findsOneWidget);
  });

  testWidgets('searches near the chosen place, nearest first', (tester) async {
    const near = GeoPoint(53.5182, -113.5010),
        far = GeoPoint(53.5985, -113.4920);
    provider.found = [
      honeyListing(name: 'Far one', storePoint: far),
      honeyListing(name: 'Near one', storePoint: near),
    ];
    final location = LocationProvider(locator: FakeLocator());
    await location.useDevice();
    await open(tester, location: location);

    expect(provider.searches.last.area, const Area(whyteAve, 10));
    expect(find.text('Within 10 km'), findsOneWidget);
    expect(find.text('150 m'), findsOneWidget);

    await tester.ensureVisible(find.text('Sort: Newest'));
    await tester.tap(find.text('Sort: Newest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nearest'));
    await tester.pumpAndSettle();
    expect(provider.searches.last.sort, SearchSort.nearest);

    // Changing the distance searches again.
    await location.setRadius(5);
    await tester.pumpAndSettle();
    expect(provider.searches.last.area, const Area(whyteAve, 5));

    // Without a place, Nearest makes no sense and is dropped.
    await location.useAnywhere();
    await tester.pumpAndSettle();
    expect(provider.searches.last.area, isNull);
    expect(provider.searches.last.sort, SearchSort.lastUpdated);
  });

  testWidgets('price, category and sorting by price', (tester) async {
    await open(tester);
    await tester.tap(find.text('Sort: Newest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lowest price'));
    await tester.pumpAndSettle();
    expect(provider.searches.last.sort, SearchSort.priceLow);
    expect(find.text('Sort: Lowest price'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('filters')));
    await tester.tap(find.byKey(const ValueKey('filters')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Under \$25'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toys'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show results'));
    await tester.pumpAndSettle();

    final last = provider.searches.last;
    expect(last.maxPrice, 25.0);
    expect(last.categories, {'Toys'});
    expect(find.text('Filters · 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove Toys'));
    await tester.pumpAndSettle();
    expect(provider.searches.last.categories, isEmpty);
    expect(provider.searches.last.maxPrice, 25.0);
  });

  testWidgets('Nearest is only offered with a place', (tester) async {
    await open(tester);
    await tester.ensureVisible(find.text('Sort: Newest'));
    await tester.tap(find.text('Sort: Newest'));
    await tester.pumpAndSettle();
    expect(find.text('Nearest'), findsNothing);
  });

  testWidgets('the map shows a pin per store', (tester) async {
    provider.found = [
      honeyListing(name: 'A', storePoint: const GeoPoint(53.5182, -113.5010)),
      honeyListing(name: 'B', storePoint: const GeoPoint(53.5182, -113.5010)),
      honeyListing(name: 'C'),
    ];
    await open(tester);
    await tester.tap(find.byIcon(Icons.map_outlined));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.bySemanticsLabel("Nature's Market, 2 products"),
      findsOneWidget,
    );
    expect(find.textContaining('1 not on the map'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.storefront));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ProductTile), findsNWidgets(2));
  });

  testWidgets('a search from elsewhere is applied', (tester) async {
    final requests = ValueNotifier<ProductQuery?>(
      const ProductQuery(requestedOnly: true),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ProductProvider>.value(value: provider),
          ChangeNotifierProvider<RequestProvider>(
            create: (_) => _FakeRequests(const []),
          ),
          ChangeNotifierProvider(
            create: (_) => LocationProvider(locator: FakeLocator()),
          ),
        ],
        child: MaterialApp(
          theme: buildTheme(),
          home: SearchPage(requests: requests),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.searches.single.requestedOnly, isTrue);

    requests.value = const ProductQuery(reportedWithin: Duration(days: 7));
    await tester.pumpAndSettle();
    expect(provider.searches.last.reportedWithin, const Duration(days: 7));
    expect(find.text('Reported this week'), findsOneWidget);
  });

  testWidgets('offers a way out when nothing matches', (tester) async {
    await open(tester);
    provider.found = [];
    await tester.ensureVisible(find.byKey(const ValueKey('filters')));
    await tester.tap(find.byKey(const ValueKey('filters')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('In stock').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show results'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing matches that yet'), findsOneWidget);
    await tester.tap(find.text('Clear search and filters'));
    await tester.pumpAndSettle();
    expect(provider.searches.last.isNarrowed, isFalse);
  });

  testWidgets('a failed load says so and can be retried', (tester) async {
    // No Supabase in tests, so the real provider fails.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ProductProvider()),
          ChangeNotifierProvider(create: (_) => RequestProvider()),
          ChangeNotifierProvider(
            create: (_) => LocationProvider(locator: FakeLocator()),
          ),
        ],
        child: const MaterialApp(home: SearchPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("Couldn't load products"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
