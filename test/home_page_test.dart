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

/// Browse loads nothing in tests.
class FakeProductProvider extends ProductProvider {
  @override
  List<ProductListing> get products => const [];
  @override
  Future<void> fetchProducts(ProductQuery query) async {}
}

Widget appWith(List<ListingRequest> requests, {Widget? home}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<UserProvider>(create: (_) => FakeUserProvider()),
    ChangeNotifierProvider<RequestProvider>(
      create: (_) => FakeRequestProvider(requests),
    ),
    ChangeNotifierProvider<ProductProvider>(
      create: (_) => FakeProductProvider(),
    ),
    ChangeNotifierProvider<LocationProvider>(
      create: (_) => LocationProvider(locator: FakeLocator()),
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
    testWidgets('greets the person and counts their stock checks', (
      tester,
    ) async {
      await tester.pumpWidget(appWith([open, answered]));
      await tester.pumpAndSettle();
      expect(find.text('Hi MockUser'), findsOneWidget);
      expect(find.bySemanticsLabel('1 waiting for a check'), findsOneWidget);
      expect(find.bySemanticsLabel('1 answered this week'), findsOneWidget);
      // The email lives on Profile now.
      expect(find.text('mockuser@nait.ca'), findsNothing);
    });

    testWidgets('lists answered checks before waiting ones', (tester) async {
      await tester.pumpWidget(appWith([open, answered]));
      await tester.pumpAndSettle();
      expect(find.byType(RequestTile), findsNWidgets(2));
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('ANSWERED'), lessThan(top('Sourdough loaf')));
      expect(top('Sourdough loaf'), lessThan(top('WAITING FOR A CHECK')));
      expect(top('WAITING FOR A CHECK'), lessThan(top('Organic Honey')));
    });

    testWidgets('says how to ask when there are no checks', (tester) async {
      await tester.pumpWidget(appWith(const []));
      await tester.pumpAndSettle();
      expect(find.text('No stock checks yet'), findsOneWidget);
      expect(find.bySemanticsLabel('0 waiting for a check'), findsOneWidget);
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
