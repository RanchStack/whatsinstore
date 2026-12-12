import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:whats_in_store_app/config/env.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/geo.dart';
import 'package:whats_in_store_app/widgets/product_tile.dart';

/// Search results on a map: one pin per store, showing how many matching
/// products it has. Tapping a pin lists them.
class ResultsMap extends StatelessWidget {
  final List<ProductListing> results;

  /// The person's location (or chosen city), drawn as a dot.
  final GeoPoint? here;

  /// Listings the person has asked for a stock check on.
  final Set<String> mine;

  const ResultsMap({
    required this.results,
    this.here,
    this.mine = const {},
    super.key,
  });

  /// Where to look when there's nothing else to go on.
  static const _edmonton = GeoPoint(53.5461, -113.4938);

  static LatLng _ll(GeoPoint p) => LatLng(p.lat, p.lng);

  @override
  Widget build(BuildContext context) {
    final byStore = <String, List<ProductListing>>{};
    for (final l in results) {
      if (l.storePoint != null) byStore.putIfAbsent(l.storeId, () => []).add(l);
    }
    final points = [
      for (final listings in byStore.values) _ll(listings.first.storePoint!),
      if (here != null) _ll(here!),
    ];
    final unmapped =
        results.length - byStore.values.fold(0, (n, l) => n + l.length);

    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCenter: _ll(here ?? _edmonton),
            initialZoom: 11,
            initialCameraFit:
                points.length < 2
                    ? null
                    : CameraFit.coordinates(
                      coordinates: points,
                      padding: const EdgeInsets.fromLTRB(48, 64, 48, 48),
                      maxZoom: 15,
                    ),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: Env.mapTilesUrl,
              userAgentPackageName: 'ca.whatsinstore.app',
            ),
            if (here != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _ll(here!),
                    width: 22,
                    height: 22,
                    child: const _HereDot(),
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                for (final listings in byStore.values)
                  Marker(
                    point: _ll(listings.first.storePoint!),
                    width: 64,
                    height: 52,
                    alignment: Alignment.topCenter,
                    child: _StorePin(
                      listings: listings,
                      mine: listings.any((l) => mine.contains(l.key)),
                      onTap: () => _showStore(context, listings),
                    ),
                  ),
              ],
            ),
            const RichAttributionWidget(
              alignment: AttributionAlignment.bottomLeft,
              attributions: [
                TextSourceAttribution('OpenStreetMap contributors'),
              ],
            ),
          ],
        ),
        if (unmapped > 0)
          Positioned(
            top: 8,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(
                  '$unmapped not on the map: their stores have no location yet',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _showStore(BuildContext context, List<ProductListing> listings) {
    final store = listings.first;
    final km =
        here == null || store.storePoint == null
            ? null
            : store.storePoint!.kmTo(here!);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.canvas,
      builder:
          (context) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: listings.length > 2 ? 0.6 : 0.4,
            minChildSize: 0.3,
            maxChildSize: 0.9,
            builder:
                (context, scroll) => ListView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.storeName,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            [
                              if (store.storeAddress != null)
                                store.storeAddress!,
                              store.storeCity,
                              if (km != null) formatDistance(km),
                            ].join(' · '),
                            style: const TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    for (final l in listings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ProductTile(
                          listing: l,
                          requestedByMe: mine.contains(l.key),
                        ),
                      ),
                  ],
                ),
          ),
    );
  }
}

class _StorePin extends StatelessWidget {
  final List<ProductListing> listings;
  final bool mine;
  final VoidCallback onTap;

  const _StorePin({
    required this.listings,
    required this.mine,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final count = listings.length;
    final requested = mine || listings.any((l) => l.isRequested);
    return Semantics(
      button: true,
      label:
          '${listings.first.storeName}, $count ${count == 1 ? 'product' : 'products'}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color:
                      requested
                          ? (mine
                              ? AppColors.availability
                              : AppColors.discovery)
                          : AppColors.canvas,
                  width: 2.5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  const Icon(Icons.storefront, size: 16, color: Colors.white),
                  Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            CustomPaint(size: const Size(14, 9), painter: _PinTip()),
          ],
        ),
      ),
    );
  }
}

class _PinTip extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path =
        Path()
          ..moveTo(0, 0)
          ..lineTo(size.width, 0)
          ..lineTo(size.width / 2, size.height)
          ..close();
    canvas.drawPath(path, Paint()..color = AppColors.primary);
  }

  @override
  bool shouldRepaint(_PinTip old) => false;
}

class _HereDot extends StatelessWidget {
  const _HereDot();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'You are here',
    child: Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2E7DF6),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0x332E7DF6), blurRadius: 0, spreadRadius: 6),
        ],
      ),
    ),
  );
}
