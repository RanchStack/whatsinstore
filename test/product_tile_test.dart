import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/widgets/product_tile.dart';

import 'fixtures.dart';

void main() {
  group('Product Tile Tests', () {
    Widget app({int openRequests = 1}) =>
        ChangeNotifierProvider<ProductProvider>(
          create: (_) => ProductProvider(),
          child: MaterialApp(
            home: Scaffold(
              body: ProductTile(
                listing: honeyListing(openRequests: openRequests),
              ),
            ),
          ),
        );

    testWidgets('displays product name and store', (tester) async {
      await tester.pumpWidget(app());
      expect(find.text('Organic Honey'), findsOneWidget);
      expect(find.text("Nature's Market, Caroline"), findsOneWidget);
    });

    testWidgets('displays size', (tester) async {
      await tester.pumpWidget(app());
      expect(find.text('size: 450g'), findsOneWidget);
    });

    testWidgets('does not display color or flavor when null', (tester) async {
      await tester.pumpWidget(app());
      expect(find.textContaining('color:'), findsNothing);
      expect(find.textContaining('flavor:'), findsNothing);
    });

    testWidgets('shows request badge only when there are open requests', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      expect(find.byIcon(Icons.query_stats), findsOneWidget);

      await tester.pumpWidget(app(openRequests: 0));
      expect(find.byIcon(Icons.query_stats), findsNothing);
    });

    testWidgets('displays last updated date', (tester) async {
      await tester.pumpWidget(app());
      final expected = 'Updated: ${formatDate(honeyListing().lastUpdated)}';
      expect(find.text(expected), findsOneWidget);
    });
  });
}
