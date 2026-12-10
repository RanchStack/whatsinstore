import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/models/user_profile.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/widgets/request_tile.dart';

import 'fixtures.dart';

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

void main() {
  late FakeUserProvider mockUserProvider;
  late Widget Function(List<ListingRequest>) appWith;

  setUp(() {
    mockUserProvider = FakeUserProvider();
    appWith =
        (requests) => MaterialApp(
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider<UserProvider>.value(
                value: mockUserProvider,
              ),
              ChangeNotifierProvider<RequestProvider>(
                create: (_) => FakeRequestProvider(requests),
              ),
            ],
            child: const HomePage(),
          ),
        );
  });

  final requests = [
    ListingRequest(listing: honeyListing(), request: honeyRequest()),
  ];

  group('User Info displays correctly', () {
    testWidgets('User email displays correctly', (tester) async {
      await tester.pumpWidget(appWith(const []));
      await tester.pumpAndSettle();

      expect(find.text(mockUserProvider.email!), findsOneWidget);
    });

    testWidgets('Username displays correctly', (tester) async {
      await tester.pumpWidget(appWith(const []));
      await tester.pumpAndSettle();

      expect(find.text(mockUserProvider.username!), findsOneWidget);
    });

    testWidgets('Username update dialog displays correctly', (tester) async {
      await tester.pumpWidget(appWith(const []));
      await tester.pumpAndSettle();

      final editButtonFinder = find.byIcon(Icons.edit);
      expect(editButtonFinder, findsOneWidget);

      await tester.tap(editButtonFinder);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);

      // The edit box starts with the current username.
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(mockUserProvider.username!),
        ),
        findsOneWidget,
      );
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });
  });

  group('User Stock Update Requests display correctly', () {
    testWidgets('No requests message displays with no stock update requests', (
      tester,
    ) async {
      await tester.pumpWidget(appWith(const []));
      await tester.pumpAndSettle();

      expect(find.text('No stock checks requested'), findsOneWidget);
    });

    testWidgets('Displays request tile when user has requests', (tester) async {
      await tester.pumpWidget(appWith(requests));
      await tester.pumpAndSettle();

      expect(find.byType(RequestTile), findsOneWidget);
      expect(find.text('WAITING FOR A CHECK'), findsOneWidget);
      expect(find.text('ANSWERED'), findsNothing);
    });

    testWidgets('Answered requests come first', (tester) async {
      await tester.pumpWidget(
        appWith([
          ...requests,
          ListingRequest(
            listing: honeyListing(name: 'Sourdough loaf'),
            request: honeyRequest(
              status: RequestStatus.answered,
              answeredAt: DateTime.now(),
            ),
          ),
        ]),
      );
      await tester.pumpAndSettle();

      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('ANSWERED'), lessThan(top('Sourdough loaf')));
      expect(top('Sourdough loaf'), lessThan(top('WAITING FOR A CHECK')));
      expect(top('WAITING FOR A CHECK'), lessThan(top('Organic Honey')));
    });
  });
}
