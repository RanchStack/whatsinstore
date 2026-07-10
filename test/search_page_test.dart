import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/pages/search_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Widget app;

  group('SearchPage filter dialog displays correctly', () {
    setUp(() {
      app = MaterialApp(
        home: ChangeNotifierProvider(
          create: (_) => ProductProvider(),
          child: const SearchPage(),
        ),
      );
    });
    testWidgets('Search dialog opens and closes correctly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      await tester.tap(find.byIcon(Icons.filter_list));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.tap(find.text('close'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('Filter options display on the Search dialog', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      await tester.tap(find.byIcon(Icons.filter_list));
      await tester.pumpAndSettle();

      expect(find.text('Name'), findsAtLeastNWidgets(2));
      expect(find.text('Store'), findsOneWidget);
      expect(find.text('City'), findsOneWidget);
    });

    testWidgets('Sort options exist on the Search dialog', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app);

      await tester.tap(find.byIcon(Icons.filter_list));
      await tester.pumpAndSettle();

      expect(find.text('Name'), findsAtLeastNWidgets(2));
      expect(find.text('Last Updated'), findsOneWidget);
      expect(find.text('Active Request'), findsOneWidget);
    });
  });

  // group('Search functionality returns correct products', () {
  //   setUp(() {
  //     app = ChangeNotifierProvider(
  //       create: (context) => ProductProvider(),
  //       child: MaterialApp(home: SearchPage()),
  //     );
  //   });
  //   testWidgets('Search without filter returns all products', (
  //     WidgetTester tester,
  //   ) async {
  //     await tester.pumpWidget(app);

  //     await tester.tap(find.byType(ElevatedButton));
  //     await tester.pump();
  //   });
  // });
}
