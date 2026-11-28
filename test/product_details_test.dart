import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/user_profile.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/widgets/product_details.dart';
import 'package:whats_in_store_app/widgets/store_picker.dart';

import 'fixtures.dart';

class _SignedInUser extends UserProvider {
  @override
  UserProfile? get userProfile => const UserProfile(id: testUserId);
  @override
  String? get userId => testUserId;
}

Widget _app({required bool isUpdate, Listing? listing}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) {
          final provider = ProductProvider();
          if (listing != null) provider.setProduct(listing);
          return provider;
        },
      ),
      ChangeNotifierProvider(create: (_) => RequestProvider()),
      ChangeNotifierProvider<UserProvider>(create: (_) => _SignedInUser()),
    ],
    child: MaterialApp(
      home: Scaffold(body: ProductDetails(isUpdate: isUpdate)),
    ),
  );
}

String? _text(WidgetTester tester, String key) =>
    tester.widget<TextFormField>(find.byKey(ValueKey(key))).controller?.text;

bool _enabled(WidgetTester tester, String key) =>
    tester.widget<TextFormField>(find.byKey(ValueKey(key))).enabled;

void main() {
  group('Stock update prefills the latest listing', () {
    testWidgets('fields show the current values', (tester) async {
      await tester.pumpWidget(_app(isUpdate: true, listing: honeyListing()));
      expect(_text(tester, 'name'), 'Organic Honey');
      expect(_text(tester, 'brand'), "B's Honey");
      expect(_text(tester, 'size'), '450g');
      expect(_text(tester, 'price'), '6.98');
      expect(_text(tester, 'qty'), '5');
      expect(find.text("Nature's Market, Caroline"), findsOneWidget);
      expect(find.text('Some'), findsOneWidget);
    });

    testWidgets('name and store are locked', (tester) async {
      await tester.pumpWidget(_app(isUpdate: true, listing: honeyListing()));
      expect(_enabled(tester, 'name'), isFalse);
      expect(
        tester.widget<StorePicker>(find.byKey(const ValueKey('store'))).enabled,
        isFalse,
      );
    });

    testWidgets('details are locked for someone else\'s product', (
      tester,
    ) async {
      await tester.pumpWidget(_app(isUpdate: true, listing: honeyListing()));
      expect(_enabled(tester, 'brand'), isFalse);
      expect(_enabled(tester, 'price'), isTrue);
      expect(
        find.textContaining('Only the person who added this product'),
        findsOneWidget,
      );
    });

    testWidgets('details are editable for your own product', (tester) async {
      await tester.pumpWidget(
        _app(isUpdate: true, listing: honeyListing(createdBy: testUserId)),
      );
      expect(_enabled(tester, 'brand'), isTrue);
      expect(
        find.textContaining('Only the person who added this product'),
        findsNothing,
      );
    });
  });

  group('Add product validation', () {
    testWidgets('requires a name and a store', (tester) async {
      await tester.pumpWidget(_app(isUpdate: false));
      await tester.ensureVisible(find.text('Save Product'));
      await tester.tap(find.text('Save Product'));
      await tester.pump();
      expect(find.text('Product Name is required'), findsOneWidget);
      expect(find.text('Store is required'), findsOneWidget);
    });

    testWidgets('rejects decimal quantity and negative price', (tester) async {
      await tester.pumpWidget(_app(isUpdate: false));
      await tester.enterText(find.byKey(const ValueKey('qty')), '1.5');
      await tester.enterText(find.byKey(const ValueKey('price')), '-2');
      await tester.ensureVisible(find.text('Save Product'));
      await tester.tap(find.text('Save Product'));
      await tester.pump();
      expect(find.text('Enter a whole number'), findsOneWidget);
      expect(find.text('Enter a valid price'), findsOneWidget);
    });
  });
}
