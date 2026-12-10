import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/widgets/variant_chips.dart';

import 'fixtures.dart';

Widget _app({
  ProductListing? listing,
  List<VariantListing> variants = const [],
  List<UpdateRequest> requests = const [],
}) {
  final provider = ProductProvider();
  if (listing != null) {
    provider.setProduct(listing, variants: variants, requests: requests);
  }
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: provider),
      ChangeNotifierProvider(create: (_) => RequestProvider()),
      ChangeNotifierProvider(create: (_) => UserProvider()),
    ],
    child: const MaterialApp(home: ProductPage()),
  );
}

void main() {
  group('ProductPage', () {
    testWidgets('single plain variant: no chips, shows its stock', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          listing: honeyListing(),
          variants: [variantListing(options: const {})],
        ),
      );
      expect(find.text('Organic Honey'), findsOneWidget);
      expect(find.text("Nature's Market"), findsOneWidget);
      expect(find.text('Caroline'), findsOneWidget);
      expect(find.text('\$ 6.98'), findsOneWidget);
      expect(find.text('Some'), findsOneWidget);
      expect(find.byType(VariantChips), findsNothing);
      expect(find.text('Request Stock Check'), findsOneWidget);
    });

    testWidgets('several variants: chips switch the stock shown', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(listing: honeyListing(variantCount: 2), variants: twoVariants()),
      );
      expect(find.byType(VariantChips), findsOneWidget);
      expect(find.text('450g · Creamy'), findsOneWidget);
      expect(find.text('\$ 6.98'), findsOneWidget);

      await tester.ensureVisible(find.text('450g · Crunchy'));
      await tester.tap(find.text('450g · Crunchy'));
      await tester.pump();
      expect(find.text('\$ 7.49'), findsOneWidget);
      expect(find.text('None'), findsOneWidget);
    });

    testWidgets('shows the request banner with the variant asked about', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          listing: honeyListing(variantCount: 2),
          variants: twoVariants(),
          requests: [honeyRequest(variantId: crunchyId)],
        ),
      );
      expect(find.textContaining('Requested On:'), findsOneWidget);
      expect(find.textContaining('(450g · Crunchy)'), findsOneWidget);
    });

    testWidgets('marks discontinued variants', (tester) async {
      await tester.pumpWidget(
        _app(
          listing: honeyListing(),
          variants: [variantListing(discontinued: true)],
        ),
      );
      expect(find.text('Discontinued'), findsOneWidget);
    });

    testWidgets('displays no product selected message when product is null', (
      tester,
    ) async {
      await tester.pumpWidget(_app());
      expect(find.text('No Product Selected'), findsOneWidget);
    });
  });
}
