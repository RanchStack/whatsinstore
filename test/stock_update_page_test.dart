import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/pages/stock_update_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';

import 'fixtures.dart';

Widget _app() {
  final provider =
      ProductProvider()
        ..setProduct(honeyListing(variantCount: 2), variants: twoVariants());
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: provider),
      ChangeNotifierProvider(create: (_) => RequestProvider()),
      ChangeNotifierProvider(create: (_) => UserProvider()),
    ],
    child: const MaterialApp(home: StockUpdatePage()),
  );
}

void main() {
  group('Stock update page', () {
    testWidgets('lists variants and can add a new one', (tester) async {
      await tester.pumpWidget(_app());
      await tester.pump();
      expect(find.text('450g · Creamy'), findsOneWidget);
      expect(find.text('450g · Crunchy'), findsOneWidget);
      expect(find.text('New size/flavor'), findsOneWidget);
      expect(find.textContaining('Last report: Some'), findsOneWidget);
    });

    testWidgets('stock fields start empty (no copying old values)', (
      tester,
    ) async {
      await tester.pumpWidget(_app());
      final price = tester.widget<TextFormField>(
        find.byKey(const ValueKey('price')),
      );
      expect(price.controller?.text, '');
    });

    testWidgets('switching variant updates the last report', (tester) async {
      await tester.pumpWidget(_app());
      await tester.tap(find.text('450g · Crunchy'));
      await tester.pump();
      expect(find.textContaining('Last report: None'), findsOneWidget);
    });

    testWidgets('saving with nothing filled in explains why', (tester) async {
      await tester.pumpWidget(_app());
      await tester.pump();
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.textContaining('Nothing to save yet'), findsOneWidget);
    });

    testWidgets('product details are editable by anyone', (tester) async {
      await tester.pumpWidget(_app());
      await tester.pump();
      await tester.ensureVisible(find.text('Fix product details'));
      await tester.tap(find.text('Fix product details'));
      await tester.pumpAndSettle();
      final name = tester.widget<TextFormField>(
        find.byKey(const ValueKey('name')),
      );
      expect(name.enabled, isTrue);
      expect(name.controller?.text, 'Organic Honey');
      expect(find.textContaining('suggestion'), findsNothing);
    });
  });
}
