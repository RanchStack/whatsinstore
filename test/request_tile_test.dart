import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/widgets/request_tile.dart';

import 'fixtures.dart';

Widget _app(UpdateRequest request, {String? variantLabel}) => MaterialApp(
  home: Scaffold(
    body: RequestTile(
      item: ListingRequest(
        listing: honeyListing(),
        request: request,
        variantLabel: variantLabel,
      ),
    ),
  ),
);

void main() {
  group('Request Tile Tests', () {
    testWidgets('displays product name, store and request date', (
      tester,
    ) async {
      final request = honeyRequest();
      await tester.pumpWidget(_app(request));
      expect(find.text('Organic Honey'), findsOneWidget);
      expect(find.text("Nature's Market"), findsOneWidget);
      expect(
        find.text('Date Requested: ${formatDate(request.createdAt)}'),
        findsOneWidget,
      );
    });

    testWidgets('shows which size/flavor was requested', (tester) async {
      await tester.pumpWidget(
        _app(honeyRequest(variantId: creamyId), variantLabel: '450g · Creamy'),
      );
      expect(find.text('450g · Creamy'), findsOneWidget);
    });

    testWidgets('open request: can cancel, no notification', (tester) async {
      await tester.pumpWidget(_app(honeyRequest()));
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(find.byIcon(Icons.notifications), findsNothing);
    });

    testWidgets('answered request: shows notification, no cancel', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          honeyRequest(
            status: RequestStatus.answered,
            answeredAt: DateTime.now().subtract(const Duration(hours: 2)),
          ),
        ),
      );
      expect(find.byIcon(Icons.notifications), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNothing);
      expect(find.text('Answered 2 h ago'), findsOneWidget);
    });
  });
}
