import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/widgets/product_details.dart';

void main() {
  late Product product;
  late Widget app;

  group('ProductDetails Attribute Tests', () {
    setUp(() {
      product = Product(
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

      app = MaterialApp(
        home: Scaffold(
          body: ChangeNotifierProvider(
            create: (context) {
              final provider = ProductProvider();
              provider.setProduct(product);
              return provider;
            },
            child: ProductDetails(isUpdate: true),
          ),
        ),
      );
    });
    testWidgets('displays product name', (tester) async {
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      final nameField = find.byKey(ValueKey('name'));
      final textField = tester.widget<TextFormField>(nameField);
      expect(textField.controller?.text, 'Organic Honey');
    });

    testWidgets('displays product store', (tester) async {
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      final storeField = find.byKey(ValueKey('store'));
      final textField = tester.widget<TextFormField>(storeField);
      expect(textField.controller?.text, "Nature's Market");
    });

    testWidgets('displays product city', (tester) async {
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      final cityField = find.byKey(ValueKey('city'));
      final textField = tester.widget<TextFormField>(cityField);
      expect(textField.controller?.text, 'Caroline');
    });

    testWidgets('displays product brand', (tester) async {
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      final brandField = find.byKey(ValueKey('brand'));
      final textField = tester.widget<TextFormField>(brandField);
      expect(textField.controller?.text, "B's Honey");
    });

    testWidgets('displays product size', (tester) async {
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      final sizeField = find.byKey(ValueKey('size'));
      final textField = tester.widget<TextFormField>(sizeField);
      expect(textField.controller?.text, '450g');
    });

    testWidgets('displays product price', (tester) async {
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      final priceField = find.byKey(ValueKey('price'));
      final textField = tester.widget<TextFormField>(priceField);
      expect(textField.controller?.text, '6.98');
    });
  });

  group(
    'ProductDetails does not allow editing certain fields when updating',
    () {
      setUp(() {
        product = Product(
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

        app = MaterialApp(
          home: Scaffold(
            body: ChangeNotifierProvider(
              create: (context) {
                final provider = ProductProvider();
                provider.setProduct(product);
                return provider;
              },
              child: ProductDetails(isUpdate: true),
            ),
          ),
        );
      });
      testWidgets(
        'ProductDetails does not allow editing product name when updating',
        (WidgetTester tester) async {
          await tester.pumpWidget(app);

          final nameField = find.byKey(ValueKey('name'));
          final nameWidget = tester.widget<TextFormField>(nameField);
          expect(nameWidget.enabled, isFalse);
        },
      );

      testWidgets(
        'ProductDetails does not allow editing product store when updating',
        (WidgetTester tester) async {
          await tester.pumpWidget(app);

          final storeField = find.byKey(ValueKey('store'));
          final storeWidget = tester.widget<TextFormField>(storeField);
          expect(storeWidget.enabled, isFalse);
        },
      );

      testWidgets(
        'ProductDetails does not allow editing product city when updating',
        (WidgetTester tester) async {
          await tester.pumpWidget(app);

          final cityField = find.byKey(ValueKey('city'));
          final cityWidget = tester.widget<TextFormField>(cityField);
          expect(cityWidget.enabled, isFalse);
        },
      );
    },
  );

  group('ProductDetails calling functions correctly', () {
    setUp(() {
      product = Product(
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

      app = MaterialApp(
        home: Scaffold(
          body: ChangeNotifierProvider(
            create: (context) {
              final provider = ProductProvider();
              provider.setProduct(product);
              return provider;
            },
            child: ProductDetails(isUpdate: true),
          ),
        ),
      );
    });
    testWidgets('ProductDetails calls _onSave when save button is pressed', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      final saveButtonFinder = find.text('Save Product');
      await tester.tap(saveButtonFinder);
      await tester.pump();
    });
  });
}
