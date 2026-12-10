import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/stock_level.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/widgets/request_tile.dart';

import 'fixtures.dart';

void main() {
  Future<void> show(
    WidgetTester tester,
    UpdateRequest request, {
    VariantListing? variant,
    int variantCount = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 366,
            child: RequestTile(
              item: ListingRequest(
                listing: honeyListing(
                  variantCount: variantCount,
                  stock: StockLevel.lots,
                ),
                request: request,
                variant: variant,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('an open request: what, where, when, and a way to cancel', (
    tester,
  ) async {
    await show(tester, honeyRequest());
    expect(find.text('Organic Honey'), findsOneWidget);
    expect(find.text("Nature's Market"), findsOneWidget);
    expect(find.text('Asked 2 days ago'), findsOneWidget);
    expect(find.byTooltip('Cancel request'), findsOneWidget);
  });

  testWidgets('shows stock for the exact size asked about, not the product', (
    tester,
  ) async {
    await show(
      tester,
      honeyRequest(variantId: creamyId),
      variant: variantListing(stockLevel: StockLevel.none, price: 7.49),
      variantCount: 2,
    );
    expect(find.text('450g · Creamy'), findsOneWidget);
    expect(find.text('Sold out'), findsOneWidget);
    expect(find.text('Lots'), findsNothing);
    expect(find.text(r'$7.49'), findsOneWidget);
    expect(find.text('3 h ago'), findsOneWidget);
  });

  testWidgets('spells out an option too short to make sense alone', (
    tester,
  ) async {
    await show(
      tester,
      honeyRequest(variantId: creamyId),
      variant: variantListing(options: const {'size': 'L'}),
    );
    expect(find.text('Size L'), findsOneWidget);
  });

  testWidgets('asking about any option shows the product overall', (
    tester,
  ) async {
    await show(tester, honeyRequest(), variantCount: 2);
    expect(find.text('Any option'), findsOneWidget);
    expect(find.text('Lots'), findsOneWidget);
  });

  testWidgets("claims nothing about an option it couldn't load", (
    tester,
  ) async {
    await show(tester, honeyRequest(variantId: creamyId), variantCount: 2);
    expect(find.text('Lots'), findsNothing);
    expect(find.text('Any option'), findsNothing);
  });

  testWidgets('an answered request says so and has no cancel', (tester) async {
    await show(
      tester,
      honeyRequest(
        status: RequestStatus.answered,
        answeredAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
    );
    expect(find.text('Answered 2 h ago'), findsOneWidget);
    expect(find.byTooltip('Cancel request'), findsNothing);
  });

  testWidgets('large type fits', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await show(
      tester,
      honeyRequest(variantId: creamyId),
      variant: variantListing(),
      variantCount: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
