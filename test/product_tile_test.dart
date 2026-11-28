import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/widgets/product_tile.dart';

import 'fixtures.dart';

Widget _app({int openRequests = 1, int variantCount = 1}) =>
    ChangeNotifierProvider<ProductProvider>(
      create: (_) => ProductProvider(),
      child: MaterialApp(
        home: Scaffold(
          body: ProductTile(
            listing: honeyListing(
              openRequests: openRequests,
              variantCount: variantCount,
            ),
          ),
        ),
      ),
    );

void main() {
  group('Product Tile Tests', () {
    testWidgets('displays product name, brand and store', (tester) async {
      await tester.pumpWidget(_app());
      expect(find.text('Organic Honey'), findsOneWidget);
      expect(find.text("B's Honey"), findsOneWidget);
      expect(find.text("Nature's Market, Caroline"), findsOneWidget);
    });

    testWidgets('shows variant count only when there are several', (
      tester,
    ) async {
      await tester.pumpWidget(_app());
      expect(find.textContaining('sizes/flavors'), findsNothing);

      await tester.pumpWidget(_app(variantCount: 3));
      expect(find.text('3 sizes/flavors'), findsOneWidget);
    });

    testWidgets('shows request badge only when there are open requests', (
      tester,
    ) async {
      await tester.pumpWidget(_app());
      expect(find.byIcon(Icons.query_stats), findsOneWidget);

      await tester.pumpWidget(_app(openRequests: 0));
      expect(find.byIcon(Icons.query_stats), findsNothing);
    });

    testWidgets('displays last updated date', (tester) async {
      await tester.pumpWidget(_app());
      final expected = 'Updated: ${formatDate(honeyListing().lastUpdated)}';
      expect(find.text(expected), findsOneWidget);
    });
  });
}
