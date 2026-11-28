import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/config/env.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/stock_level.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/utils/text.dart';

void main() {
  group('Listing.fromMap', () {
    final row = {
      'product_id': 'p1',
      'name': 'Organic Honey',
      'brand': null,
      'store_id': 's1',
      'store_name': "Nature's Market",
      'store_city': 'Caroline',
      'store_is_claimed': true,
      'stock_level': 'few',
      'quantity': 3,
      'price': 6, // numeric can arrive as an int
      'photo_path': 'u1/123.jpg',
      'image_path': 'u1/100.jpg',
      'is_official': true,
      'reported_at': '2026-11-28T18:00:00+00:00',
      'last_updated': '2026-11-28T18:00:00+00:00',
      'open_requests': 2,
    };

    test('parses all fields', () {
      final listing = Listing.fromMap(row);
      expect(listing.name, 'Organic Honey');
      expect(listing.storeName, "Nature's Market");
      expect(listing.stockLevel, StockLevel.few);
      expect(listing.price, 6.0);
      expect(listing.quantity, 3);
      expect(listing.isOfficial, isTrue);
      expect(listing.isRequested, isTrue);
      expect(listing.key, 'p1@s1');
      expect(listing.lastUpdated.toUtc(), DateTime.utc(2026, 11, 28, 18));
    });

    test('prefers the latest report photo over the product photo', () {
      expect(Listing.fromMap(row).imageUrl, Env.photoUrl('u1/123.jpg'));
      final noReportPhoto = Listing.fromMap({...row, 'photo_path': null});
      expect(noReportPhoto.imageUrl, Env.photoUrl('u1/100.jpg'));
    });

    test('handles a listing with no stock report', () {
      final listing = Listing.fromMap({
        ...row,
        'stock_level': null,
        'quantity': null,
        'price': null,
        'reported_at': null,
        'open_requests': 0,
      });
      expect(listing.stockLevel, isNull);
      expect(listing.price, isNull);
      expect(listing.reportedAt, isNull);
      expect(listing.isRequested, isFalse);
    });
  });

  test('UpdateRequest.fromMap parses status and dates', () {
    final request = UpdateRequest.fromMap({
      'id': 'r1',
      'product_id': 'p1',
      'store_id': 's1',
      'requester_id': 'u1',
      'status': 'answered',
      'created_at': '2026-11-27T10:00:00+00:00',
      'answered_at': '2026-11-28T10:00:00+00:00',
    });
    expect(request.isAnswered, isTrue);
    expect(request.isOpen, isFalse);
    expect(request.listingKey, 'p1@s1');
    expect(request.answeredAt!.toUtc(), DateTime.utc(2026, 11, 28, 10));
  });

  test('StockReportInput sends the enum name the database expects', () {
    const input = StockReportInput(stockLevel: StockLevel.lots, quantity: 2);
    expect(input.toMap(), {
      'stock_level': 'lots',
      'quantity': 2,
      'price': null,
    });
    expect(StockLevel.fromDb('bogus'), isNull);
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
    expect(timeAgo(DateTime(2026, 11, 1), now: now), '2026-11-01');
  });
}
