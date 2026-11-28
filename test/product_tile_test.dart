import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/product_update_request.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/widgets/product_tile.dart';

void main() {
  group('Product Tile Tests', () {
    Product product = Product(
      id: '4fZ8KXqRm2hTD7aU9cLw',
      name: 'Organic Honey',
      store: "Nature's Market",
      city: 'Caroline',
      brand: "B's Honey",
      size: '450g',
      price: 6.98,
      lastUpdated: DateTime.now().subtract(Duration(days: 7)),
      isRequested: true,
    );

    UpdateRequest request = UpdateRequest(
      userId: 'Jd7pRzTnXFhOq92vLw3mYcBaZtU1',
      productId: '4fZ8KXqRm2hTD7aU9cLw',
      createdDate: DateTime.now(),
      isActive: true,
    );

    late ProductUpdateRequest productUpdateRequest;
    late Widget app;

    setUp(() {
      productUpdateRequest = ProductUpdateRequest(
        product: product,
        request: request,
      );
      app = ChangeNotifierProvider<ProductProvider>(
        create: (_) => ProductProvider(),
        child: MaterialApp(
          home: Scaffold(
            body: ProductTile(productUpdateRequest: productUpdateRequest),
          ),
        ),
      );
    });

    testWidgets('ProductTile displays product name', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      final nameFinder = find.text(productUpdateRequest.product.name);

      expect(nameFinder, findsOneWidget);
    });

    testWidgets('ProductTile displays size', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      final sizeFinder = find.text('size: ${productUpdateRequest.product.size}');

      expect(sizeFinder, findsOneWidget);
    });

    testWidgets('ProductTile does not display color when null', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      final colorFinder = find.textContaining('color:');

      expect(colorFinder, findsNothing);
    });

    testWidgets('ProductTile does not display flavor when null', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      final flavorFinder = find.textContaining('flavor:');

      expect(flavorFinder, findsNothing);
    });

    testWidgets('ProductTile displays request icon if product is requested', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      final iconFinder = find.byIcon(Icons.query_stats);

      expect(iconFinder, findsOneWidget);
    });

    testWidgets('ProductTile displays last updated date correctly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      final expectedDateText =
          'Updated: ${product.lastUpdated.toLocal().toString().split(' ')[0]}';
      final dateFinder = find.text(expectedDateText);

      expect(dateFinder, findsOneWidget);
    });
  });
}
