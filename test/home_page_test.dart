import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/product_update_request.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/widgets/request_tile.dart';
import 'mocks/home_page_test.mocks.dart';

// found info here: https://pub.dev/packages/mockito & https://docs.flutter.dev/cookbook/testing/unit/mocking
@GenerateMocks([UserProvider, RequestProvider])

void main() {
  late MockUserProvider mockUserProvider;
  late MockRequestProvider mockRequestProvider;
  late Widget app;
  late List<ProductUpdateRequest> requests;

  setUp(() {
    mockUserProvider = MockUserProvider();
    mockRequestProvider = MockRequestProvider();

    app = MaterialApp(
      home: MultiProvider(
        providers: [
          ChangeNotifierProvider<UserProvider>.value(value: mockUserProvider),
          ChangeNotifierProvider<RequestProvider>.value(
            value: mockRequestProvider,
          ),
        ],
        child: const HomePage(),
      ),
    );

    when(mockUserProvider.userId).thenReturn('12345');
    when(mockUserProvider.username).thenReturn('MockUser');
    when(mockUserProvider.email).thenReturn('mockuser@nait.ca');
    when(mockUserProvider.setProfile()).thenAnswer((_) async {});
    when(mockUserProvider.userProfile).thenReturn(null);

    requests = [
      ProductUpdateRequest(
        product: Product(
          id: '4fZ8KXqRm2hTD7aU9cLw',
          name: 'Organic Honey',
          store: "Nature's Market",
          city: 'Caroline',
          brand: "B's Honey",
          size: '450g',
          price: 6.98,
          lastUpdated: DateTime.now().subtract(Duration(days: 7)),
          isRequested: true,
        ),
        request: UpdateRequest(
          userId: 'Jd7pRzTnXFhOq92vLw3mYcBaZtU1',
          productId: '4fZ8KXqRm2hTD7aU9cLw',
          createdDate: DateTime.now(),
          isActive: true,
        ),
      ),
    ];
  });

  group('User Info displays correctly', () {
    testWidgets('User email displays correctly', (tester) async {
      when(mockRequestProvider.userRequests).thenReturn([]);

      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      expect(find.text(mockUserProvider.email!), findsOneWidget);
    });

    testWidgets('Username displays correctly', (tester) async {
      when(mockRequestProvider.userRequests).thenReturn([]);

      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      expect(find.text(mockUserProvider.username!), findsOneWidget);
    });

    testWidgets('Username update dialog displays correctly', (tester) async {
      when(mockRequestProvider.userRequests).thenReturn([]);

      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      final editButtonFinder = find.byIcon(Icons.edit);
      expect(editButtonFinder, findsOneWidget);

      await tester.tap(editButtonFinder);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);

      expect(find.text(mockUserProvider.username!), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });
  });

  group('User Stock Update Requests display correctly', () {
    testWidgets('No requests message displays with no stock update requests', (
      tester,
    ) async {
      when(mockRequestProvider.userRequests).thenReturn([]);

      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      expect(find.text('no stock updates requested'), findsOneWidget);
    });

    testWidgets('Displays request tile when user has requests', (tester) async {
      when(mockRequestProvider.userRequests).thenReturn(requests);

      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      expect(find.byType(RequestTile), findsOneWidget);
    });
  });
}
