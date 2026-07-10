import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/product_update_request.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/widgets/request_tile.dart';

void main() {
  group('Request Tile Tests', () {
    Product product = Product(
      id: '4fZ8KXqRm2hTD7aU9cLw',
      name: 'Organic Honey',
      store: "Nature's Market",
      city: 'Caroline',
      brand: "B's Honey",
      size: '450g',
      price: 6.98,
      lastUpdated: DateTime.now(),
      isRequested: true,
    );

    UpdateRequest request = UpdateRequest(
      userId: 'Jd7pRzTnXFhOq92vLw3mYcBaZtU1',
      productId: '4fZ8KXqRm2hTD7aU9cLw',
      createdDate: DateTime.now().subtract(Duration(days: 7)),
      isActive: true,
    );

    late ProductUpdateRequest productUpdateRequest;
    late Widget app;

    setUp(() {
      productUpdateRequest = ProductUpdateRequest(
        product: product,
        request: request,
      );
      app = MaterialApp(
        home: Scaffold(body: RequestTile(product: productUpdateRequest)),
      );
    });

    testWidgets('RequestTile displays product name', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      final nameFinder = find.text(product.name);

      expect(nameFinder, findsOneWidget);
    });

    testWidgets('RequestTile displays request date', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      final dateFinder = find.text('Date Requested: ${request.createdDate.toLocal().toString().split(' ')[0]}');

      expect(dateFinder, findsOneWidget);
    });

    testWidgets(
      'RequestTile shows notification icon when product is updated after request',
      (WidgetTester tester) async {
        await tester.pumpWidget(app);

        final iconFinder = find.byIcon(Icons.notifications);

        expect(iconFinder, findsOneWidget);
      },
    );

    testWidgets('RequestTile displays close icon button', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      final closeIconFinder = find.byIcon(Icons.close);

      expect(closeIconFinder, findsOneWidget);
    });
  });
}
