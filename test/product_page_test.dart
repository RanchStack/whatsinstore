import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';

class MockRequestProvider extends Mock implements RequestProvider {}

void main() {
  group('ProductPage', () {
    late MaterialApp app;
    late MockRequestProvider mockRequestProvider;
    late Product testProduct;

    setUp(() {
      mockRequestProvider = MockRequestProvider();
      testProduct = Product(
        id: '1',
        name: 'Test Product',
        store: 'Test Store',
        city: 'Test City',
        brand: 'Test Brand',
        description: 'Test Description',
        size: 'Large',
        color: 'Red',
        flavor: 'Vanilla',
        price: 10.99,
        //stockLevel: 'Some',
        quantity: 5,
        lastUpdated: DateTime.now(),
      );
      app = MaterialApp(
        home: ChangeNotifierProvider<ProductProvider>(
          create: (_) => ProductProvider()..setProduct(testProduct),
          child: ChangeNotifierProvider<RequestProvider>(
            create: (_) => mockRequestProvider,
            child: ChangeNotifierProvider<UserProvider>(
              create: (_) => UserProvider(),
              child: ChangeNotifierProvider<UserProvider>(
                create: (_) => UserProvider(),
                child: ProductPage(),
              ),
            ),
          ),
        ),
      );
    });

    testWidgets('displays product details', (WidgetTester tester) async {
      await tester.pumpWidget(app);

      expect(find.text('Test Product'), findsOneWidget);
      expect(find.text('Test Store'), findsOneWidget);
      expect(find.text('Test City'), findsOneWidget);
      expect(find.text('\$ 10.99'), findsOneWidget);
    });

    testWidgets('displays no product selected message when product is null', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ProductProvider>(
            create: (_) => ProductProvider(),
            child: ChangeNotifierProvider<RequestProvider>(
              create: (_) => mockRequestProvider,
              child: ChangeNotifierProvider<UserProvider>(
                create: (_) => UserProvider(),
                child: ProductPage(),
              ),
            ),
          ),
        ),
      );

      expect(find.text('No Product Selected'), findsOneWidget);
    });
  });
}
