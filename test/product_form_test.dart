import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/widgets/product_form.dart';

Widget _app() => ChangeNotifierProvider(
  create: (_) => ProductProvider(),
  child: const MaterialApp(home: Scaffold(body: ProductForm())),
);

Future<void> _save(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Save Product'));
  await tester.tap(find.text('Save Product'));
  await tester.pump();
}

void main() {
  group('Add product form', () {
    testWidgets('has size, color and flavor fields', (tester) async {
      await tester.pumpWidget(_app());
      expect(find.byKey(const ValueKey('option-size')), findsOneWidget);
      expect(find.byKey(const ValueKey('option-color')), findsOneWidget);
      expect(find.byKey(const ValueKey('option-flavor')), findsOneWidget);
    });

    testWidgets('can add another option', (tester) async {
      await tester.pumpWidget(_app());
      await tester.ensureVisible(find.text('Add another option'));
      await tester.tap(find.text('Add another option'));
      await tester.pump();
      expect(find.text('Option'), findsOneWidget);
    });

    testWidgets('requires a name and a store', (tester) async {
      await tester.pumpWidget(_app());
      await _save(tester);
      expect(find.text('Product Name is required'), findsOneWidget);
      expect(find.text('Store is required'), findsOneWidget);
    });

    testWidgets('rejects bad quantity, price and barcode', (tester) async {
      await tester.pumpWidget(_app());
      await tester.enterText(find.byKey(const ValueKey('qty')), '1.5');
      await tester.enterText(find.byKey(const ValueKey('price')), '-2');
      await tester.enterText(find.byKey(const ValueKey('barcode')), '12ab');
      await _save(tester);
      expect(find.text('Enter a whole number'), findsOneWidget);
      expect(find.text('Enter a valid price'), findsOneWidget);
      expect(find.text('8–14 digits'), findsOneWidget);
    });
  });
}
