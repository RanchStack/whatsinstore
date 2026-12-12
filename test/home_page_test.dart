import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/models/user_profile.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/pages/app_shell.dart';
import 'package:whats_in_store_app/pages/create_product.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/pages/search_page.dart';
import 'package:whats_in_store_app/providers/location_provider.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/geo.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/widgets/request_tile.dart';

import 'fixtures.dart';
import 'location_fakes.dart';

class FakeUserProvider extends UserProvider {
  @override
  UserProfile? get userProfile => const UserProfile(
    id: testUserId,
    email: 'mockuser@nait.ca',
    username: 'MockUser',
  );
  @override
  String? get userId => userProfile!.id;
  @override
  String? get username => userProfile!.username;
  @override
  String? get email => userProfile!.email;
  @override
  Future<void> setProfile() async {}
}

class FakeRequestProvider extends RequestProvider {
  FakeRequestProvider(this.requests);
  final List<ListingRequest> requests;
  @override
  List<ListingRequest> get userRequests => requests;
  @override
  Future<void> fetchUserRequests(String userId) async {}
}

/// Browse loads nothing in tests; Home's counts are made up.
class FakeProductProvider extends ProductProvider {
  final searches = <ProductQuery>[];
  @override
  List<ProductListing> get products => const [];
  @override
  Future<void> fetchProducts(ProductQuery query) async => searches.add(query);
  @override
  Future<int> count(ProductQuery query) async =>
      query.requestedOnly ? 2 : (query.reportedWithin != null ? 5 : 0);
}

Widget appWith(
  List<ListingRequest> requests, {
  Widget? home,
  LocationProvider? location,
  FakeProductProvider? products,
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<UserProvider>(create: (_) => FakeUserProvider()),
    ChangeNotifierProvider<RequestProvider>(
      create: (_) => FakeRequestProvider(requests),
    ),
    ChangeNotifierProvider<ProductProvider>.value(
      value: products ?? FakeProductProvider(),
    ),
    ChangeNotifierProvider<LocationProvider>.value(
      value: location ?? LocationProvider(locator: FakeLocator()),
    ),
  ],
  child: MaterialApp(theme: buildTheme(), home: home ?? const AppShell()),
);

final open = ListingRequest(listing: honeyListing(), request: honeyRequest());
final answered = ListingRequest(
  listing: honeyListing(name: 'Sourdough loaf'),
  request: honeyRequest(
    id: '55555555-5555-5555-5555-555555555556',
    status: RequestStatus.answered,
    answeredAt: DateTime.now(),
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Home', () {
    testWidgets('greets the person and invites them to set a location', (
      tester,
    ) async {
      await tester.pumpWidget(appWith([open, answered]));
      await tester.pumpAndSettle();
      expect(find.text('Hi MockUser'), findsOneWidget);
      expect(find.text("See what's near you"), findsOneWidget);
      // The email lives on Profile now.
      expect(find.text('mockuser@nait.ca'), findsNothing);

      await tester.tap(find.text("See what's near you"));
      await tester.pumpAndSettle();
      expect(find.text('Search near'), findsOneWidget);
    });

    testWidgets('counts requests and updates near the person', (tester) async {
      final location = LocationProvider(locator: FakeLocator());
      await location.useDevice();
      final products = FakeProductProvider();
      await tester.pumpWidget(
        appWith(const [], location: location, products: products),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('2 requests near you'), findsOneWidget);
      expect(find.bySemanticsLabel('5 updates this week'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('2 requests near you'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchPage), findsOneWidget);
      final last = products.searches.last;
      expect(last.requestedOnly, isTrue);
      expect(last.area, const Area(whyteAve, 10));
    });

    testWidgets('a chosen city is named', (tester) async {
      final location = LocationProvider(locator: FakeLocator());
      await location.useCity(edmonton);
      await tester.pumpWidget(appWith(const [], location: location));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('2 requests near Edmonton'), findsOneWidget);
    });

    testWidgets('shows the 3 latest checks, newest activity first', (
      tester,
    ) async {
      // Open checks were asked [hoursAgo]; answered ones were asked long
      // before and answered [hoursAgo].
      UpdateRequest req(String id, {required int hoursAgo, bool done = false}) {
        final at = DateTime.now().subtract(Duration(hours: hoursAgo));
        return honeyRequest(
          id: id,
          createdAt: done ? at.subtract(const Duration(days: 2)) : at,
          status: done ? RequestStatus.answered : RequestStatus.open,
          answeredAt: done ? at : null,
        );
      }

      ListingRequest item(String name, UpdateRequest r) =>
          ListingRequest(listing: honeyListing(name: name), request: r);
      await tester.pumpWidget(
        appWith([
          item('Oldest', req('1', hoursAgo: 40)),
          item('Answered just now', req('2', hoursAgo: 1, done: true)),
          item('Asked recently', req('3', hoursAgo: 0)),
          item('Middle', req('4', hoursAgo: 10)),
        ]),
      );
      await tester.pumpAndSettle();
      expect(find.text('YOUR LATEST CHECKS'), findsOneWidget);
      expect(find.byType(RequestTile), findsNWidgets(3));
      expect(find.text('Oldest'), findsNothing);
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('Asked recently'), lessThan(top('Answered just now')));
      expect(top('Answered just now'), lessThan(top('Middle')));

      await tester.tap(find.text('See all 4'));
      await tester.pumpAndSettle();
      expect(find.text('Your stock checks'), findsOneWidget);
      expect(find.text('Oldest'), findsOneWidget);
      expect(find.text('ANSWERED THIS WEEK'), findsOneWidget);
      expect(find.text('WAITING FOR A CHECK'), findsOneWidget);
    });

    testWidgets('a green badge shows new answers until they are seen', (
      tester,
    ) async {
      await tester.pumpWidget(appWith([open, answered]));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Requests, 1 new answer'), findsOneWidget);
      final badge = tester.widget<Badge>(find.byType(Badge));
      expect(badge.backgroundColor, AppColors.availability);

      await tester.tap(find.text('Requests'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestTile), findsNWidgets(2));
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('ANSWERED THIS WEEK'), lessThan(top('Sourdough loaf')));
      expect(top('Sourdough loaf'), lessThan(top('WAITING FOR A CHECK')));
      expect(top('WAITING FOR A CHECK'), lessThan(top('Organic Honey')));
      expect(find.byTooltip('Requests'), findsOneWidget, reason: 'seen');
    });

    testWidgets('waiting requests alone show no badge', (tester) async {
      await tester.pumpWidget(appWith([open]));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Requests'), findsOneWidget);
      expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
    });

    testWidgets('says how to ask when there are no checks', (tester) async {
      await tester.pumpWidget(appWith(const []));
      await tester.pumpAndSettle();
      expect(find.text('No stock checks yet'), findsOneWidget);
    });
  });

  group('Tabs', () {
    testWidgets('Browse opens the search page without its own add button', (
      tester,
    ) async {
      await tester.pumpWidget(appWith(const []));
      await tester.pumpAndSettle();
      expect(
        find.byType(SearchPage),
        findsNothing,
        reason: 'built when opened',
      );
      await tester.tap(find.text('Browse'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchPage), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('the avatar and the Profile tab open the profile', (
      tester,
    ) async {
      await tester.pumpWidget(appWith(const []));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Your profile'));
      await tester.pumpAndSettle();
      expect(find.text('mockuser@nait.ca'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);

      await tester.tap(find.text('Edit username'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('MockUser'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Add opens the add-product page and stays on the tab', (
      tester,
    ) async {
      await tester.pumpWidget(appWith(const []));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add product'));
      await tester.pumpAndSettle();
      expect(find.byType(CreateProduct), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Hi MockUser'), findsOneWidget);
    });

    testWidgets('Back on another tab goes Home first', (tester) async {
      await tester.pumpWidget(appWith(const []));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        0,
      );
    });
  });

  testWidgets('Home alone works without the tabs', (tester) async {
    await tester.pumpWidget(appWith([open], home: const HomePage()));
    await tester.pumpAndSettle();
    expect(find.byType(RequestTile), findsOneWidget);
  });
}
