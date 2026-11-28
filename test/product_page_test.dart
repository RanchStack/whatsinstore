import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';

import 'fixtures.dart';

Widget _app(Listing? listing) => MultiProvider(
  providers: [
    ChangeNotifierProvider(
      create: (_) {
        final provider = ProductProvider();
        if (listing != null) provider.setProduct(listing);
        return provider;
      },
    ),
    ChangeNotifierProvider(create: (_) => RequestProvider()),
    ChangeNotifierProvider(create: (_) => UserProvider()),
  ],
  child: const MaterialApp(home: ProductPage()),
);

void main() {
  group('ProductPage', () {
    testWidgets('displays product details', (tester) async {
      await tester.pumpWidget(_app(honeyListing()));
      expect(find.text('Organic Honey'), findsOneWidget);
      expect(find.text("Nature's Market"), findsOneWidget);
      expect(find.text('Caroline'), findsOneWidget);
      expect(find.text('\$ 6.98'), findsOneWidget);
      expect(find.text('Some'), findsOneWidget);
      expect(find.text('Request Stock Check'), findsOneWidget);
    });

    testWidgets('shows the request banner when the user has asked', (
      tester,
    ) async {
      final provider =
          ProductProvider()..setProduct(honeyListing(), honeyRequest());
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: provider),
            ChangeNotifierProvider(create: (_) => RequestProvider()),
            ChangeNotifierProvider(create: (_) => UserProvider()),
          ],
          child: const MaterialApp(home: ProductPage()),
        ),
      );
      expect(find.textContaining('Requested On:'), findsOneWidget);
      expect(find.text('Request Stock Check'), findsNothing);
    });

    testWidgets('displays no product selected message when product is null', (
      tester,
    ) async {
      await tester.pumpWidget(_app(null));
      expect(find.text('No Product Selected'), findsOneWidget);
    });
  });
}
