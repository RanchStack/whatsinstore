import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/stock_level.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/widgets/product_tile.dart';

import 'fixtures.dart';

void main() {
  for (final (name, build) in <(String, Widget Function(ProductListing))>[
    ('list card', (l) => ProductTile(listing: l)),
    ('grid card', (l) => ProductGridTile(listing: l)),
  ]) {
    group(name, () {
      Future<void> show(WidgetTester tester, ProductListing listing) =>
          tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: name == 'grid card' ? 177 : 366,
                    child: Builder(
                      builder:
                          (context) => SizedBox(
                            height:
                                name == 'grid card'
                                    ? ProductGridTile.heightFor(context, 177)
                                    : null,
                            child: build(listing),
                          ),
                    ),
                  ),
                ),
              ),
            ),
          );

      testWidgets('shows the product, store, price and how fresh it is', (
        tester,
      ) async {
        await show(tester, honeyListing());
        expect(find.text('Organic Honey'), findsOneWidget);
        expect(find.text("Nature's Market"), findsOneWidget);
        expect(find.text(r'$6.98'), findsOneWidget);
        expect(find.text('7 days ago'), findsOneWidget);
      });

      testWidgets('labels the stock', (tester) async {
        for (final (level, label) in [
          (StockLevel.lots, 'Lots'),
          (StockLevel.some, 'Some'),
          (StockLevel.few, 'Few left'),
          (StockLevel.none, 'Sold out'),
        ]) {
          await show(tester, honeyListing(stock: level));
          expect(find.text(label), findsOneWidget);
        }
      });

      testWidgets('never calls a product sold out without a report saying so', (
        tester,
      ) async {
        await show(tester, honeyListing(stock: null));
        expect(find.text('In stock'), findsOneWidget);
        await show(tester, honeyListing(stock: null, inStockCount: 0));
        expect(find.text('Stock unknown'), findsOneWidget);
        await show(
          tester,
          honeyListing(stock: null, inStockCount: 0, reported: false),
        );
        expect(find.text('No reports yet'), findsOneWidget);
      });

      testWidgets('says how many people are asking', (tester) async {
        await show(tester, honeyListing(openRequests: 2));
        expect(find.text('2 asking'), findsOneWidget);
        await show(tester, honeyListing(openRequests: 0));
        expect(find.textContaining('asking'), findsNothing);
      });

      testWidgets('ticks claimed stores', (tester) async {
        await show(tester, honeyListing());
        expect(find.byIcon(Icons.verified), findsNothing);
        await show(tester, honeyListing(claimed: true));
        expect(find.byIcon(Icons.verified), findsOneWidget);
      });

      testWidgets('fits long text and large type without overflowing', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await show(
          tester,
          honeyListing(
            name: 'Extra large organic wildflower honey, unpasteurized, 3 kg',
            openRequests: 12,
            claimed: true,
            stock: StockLevel.few,
            maxPrice: 109.99,
          ),
        );
        expect(tester.takeException(), isNull);
      });
    });
  }

  test('the price says "from" only when variants differ', () {
    expect(honeyListing().priceLabel, r'$6.98');
    expect(honeyListing(maxPrice: 8).priceLabel, r'from $6.98');
    expect(honeyListing(minPrice: null).priceLabel, isNull);
  });
}
