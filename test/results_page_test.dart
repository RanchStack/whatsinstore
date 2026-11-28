import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/pages/results_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProductProvider productProvider;

  setUp(() {
    productProvider = ProductProvider();
  });
  group('Results Page works as expected', () {
    testWidgets('Displays message when no results match', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ProductProvider>(
            create: (_) => productProvider,
            child: const ResultsPage(),
          ),
        ),
      );

      expect(find.text("no products match your search"), findsOneWidget);
    });
  });
}
