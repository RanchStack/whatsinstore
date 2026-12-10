import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/config/env.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/product_edit.dart';
import 'package:whats_in_store_app/models/stock_level.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/models/variant.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/utils/options.dart';
import 'package:whats_in_store_app/utils/text.dart';

import 'fixtures.dart';

void main() {
  group('ProductListing.fromMap', () {
    final row = {
      'product_id': 'p1',
      'name': 'Organic Honey',
      'brand': null,
      'store_id': 's1',
      'store_name': "Nature's Market",
      'store_city': 'Caroline',
      'store_is_claimed': true,
      'variant_count': 3,
      'in_stock_count': 2,
      'latest_photo_path': 'u1/123.jpg',
      'image_path': 'u1/100.jpg',
      'last_updated': '2026-11-28T18:00:00+00:00',
      'open_requests': 2,
    };

    test('parses all fields', () {
      final listing = ProductListing.fromMap(row);
      expect(listing.name, 'Organic Honey');
      expect(listing.variantCount, 3);
      expect(listing.inStockCount, 2);
      expect(listing.isRequested, isTrue);
      expect(listing.storeIsClaimed, isTrue);
      expect(listing.key, 'p1@s1');
      expect(listing.lastUpdated.toUtc(), DateTime.utc(2026, 11, 28, 18));
    });

    test('prefers the latest report photo over the product photo', () {
      expect(ProductListing.fromMap(row).imageUrl, Env.photoUrl('u1/123.jpg'));
      final noReport = ProductListing.fromMap({
        ...row,
        'latest_photo_path': null,
      });
      expect(noReport.imageUrl, Env.photoUrl('u1/100.jpg'));
    });
  });

  test('VariantListing.fromMap parses options and the latest report', () {
    final v = VariantListing.fromMap({
      'product_id': 'p1',
      'store_id': 's1',
      'variant_id': 'v1',
      'options': {'flavor': 'Creamy', 'size': '1 kg'},
      'barcode': '06038318034',
      'discontinued_at': null,
      'report_id': 'r1',
      'stock_level': 'few',
      'quantity': 3,
      'price': 6, // numeric can arrive as an int
      'is_official': true,
      'reported_at': '2026-11-28T18:00:00+00:00',
      'last_updated': '2026-11-28T18:00:00+00:00',
      'open_requests': 1,
    });
    expect(v.label, '1 kg · Creamy'); // size before flavor
    expect(v.stockLevel, StockLevel.few);
    expect(v.price, 6.0);
    expect(v.isOfficial, isTrue);
    expect(v.variant.isDiscontinued, isFalse);
  });

  test('sortVariants puts discontinued ones last', () {
    final sorted = sortVariants([
      variantListing(id: 'a', options: {'flavor': 'Apple'}, discontinued: true),
      variantListing(id: 'b', options: {'flavor': 'Berry'}),
    ]);
    expect(sorted.map((v) => v.variantId), ['b', 'a']);
  });

  test('UpdateRequest.fromMap parses status, variant and dates', () {
    final request = UpdateRequest.fromMap({
      'id': 'r1',
      'product_id': 'p1',
      'store_id': 's1',
      'variant_id': null,
      'requester_id': 'u1',
      'status': 'answered',
      'created_at': '2026-11-27T10:00:00+00:00',
      'answered_at': '2026-11-28T10:00:00+00:00',
    });
    expect(request.isAnswered, isTrue);
    expect(request.isAnyVariant, isTrue);
    expect(request.listingKey, 'p1@s1');
  });

  test('StockReportInput', () {
    const input = StockReportInput(stockLevel: StockLevel.lots, quantity: 2);
    expect(input.toMap(), {
      'stock_level': 'lots',
      'quantity': 2,
      'price': null,
    });
    expect(const StockReportInput().isEmpty, isTrue);
    expect(StockLevel.fromDb('bogus'), isNull);
  });

  group('ProductEdit', () {
    test('describes an update', () {
      final edit = ProductEdit.fromMap({
        'id': 7,
        'product_id': 'p1',
        'variant_id': null,
        'editor_id': 'u1',
        'editor': {'username': 'dani', 'display_name': 'Dani'},
        'action': 'update',
        'old_values': {'brand': null, 'name': 'Honey'},
        'new_values': {'brand': "B's Honey", 'name': 'Organic Honey'},
        'created_at': '2026-11-28T10:00:00+00:00',
      });
      expect(edit.editorName, 'dani');
      expect(edit.canRestore, isTrue);
      expect(edit.describe(), [
        "Brand: (empty) → B's Honey",
        'Name: Honey → Organic Honey',
      ]);
    });

    test('describes variant changes', () {
      final edit = ProductEdit.fromMap({
        'id': 8,
        'product_id': 'p1',
        'variant_id': 'v1',
        'action': 'update',
        'old_values': {'options': {}, 'discontinued_at': null},
        'new_values': {
          'options': {'flavor': 'Creamy'},
          'discontinued_at': '2026-11-28T10:00:00+00:00',
        },
        'created_at': '2026-11-28T10:00:00+00:00',
      });
      expect(edit.editorName, isNull);
      expect(edit.describe(), [
        'Size/flavor: Standard → Creamy',
        'Still sold: yes → no',
      ]);
    });

    test('creations cannot be restored', () {
      final edit = ProductEdit.fromMap({
        'id': 9,
        'product_id': 'p1',
        'action': 'insert',
        'old_values': null,
        'new_values': {'name': 'Organic Honey'},
        'created_at': '2026-11-28T10:00:00+00:00',
      });
      expect(edit.canRestore, isFalse);
      expect(edit.describe(), ['Name: Organic Honey']);
    });
  });

  group('options utils', () {
    test('normalizeOptionKey', () {
      expect(normalizeOptionKey(' Pack Size '), 'pack_size');
      expect(normalizeOptionKey('Scent!'), 'scent');
      expect(isValidOptionKey('pack_size'), isTrue);
      expect(isValidOptionKey('2pack'), isFalse);
    });

    test('labels in a stable order', () {
      expect(optionsLabel({}), 'Standard');
      expect(
        optionsLabel({'scent': 'Lavender', 'pack': '3', 'size': 'Large'}),
        'Large · Lavender · 3',
      );
      expect(optionKeyLabel('pack_size'), 'Pack size');
    });

    test('sameOptions ignores key order', () {
      expect(sameOptions({'a': '1', 'b': '2'}, {'b': '2', 'a': '1'}), isTrue);
      expect(sameOptions({'a': '1'}, {'a': '2'}), isFalse);
      expect(parseOptions({'size': '1 kg', 'bad': 3}), {'size': '1 kg'});
    });

    test('Variant.isPlain', () {
      expect(const Variant(id: 'v', productId: 'p').isPlain, isTrue);
    });
  });

  group('text utils', () {
    test('cleanText collapses whitespace', () {
      expect(cleanText('  Big   Box  Store '), 'Big Box Store');
      expect(nullIfEmpty('   '), isNull);
    });

    test('escapeLike escapes wildcards', () {
      expect(escapeLike(r'50%_off\'), r'50\%\_off\\');
    });

    test('quoteFilter quotes commas and parens safely', () {
      expect(quoteFilter('a,b(c)"d'), r'"a,b(c)\"d"');
    });
  });

  test('timeAgo', () {
    final now = DateTime(2026, 11, 28, 12);
    expect(timeAgo(now, now: now), 'just now');
    expect(
      timeAgo(now.subtract(const Duration(minutes: 5)), now: now),
      '5 min ago',
    );
    expect(
      timeAgo(now.subtract(const Duration(hours: 3)), now: now),
      '3 h ago',
    );
    expect(
      timeAgo(now.subtract(const Duration(days: 1)), now: now),
      '1 day ago',
    );
    String daysAgo(int days) =>
        timeAgo(now.subtract(Duration(days: days)), now: now);
    expect(daysAgo(13), '13 days ago');
    expect(daysAgo(14), '2 weeks ago');
    expect(daysAgo(59), '8 weeks ago');
    expect(timeAgo(DateTime(2026, 8, 1), now: now), '2026-08-01');
  });
}
