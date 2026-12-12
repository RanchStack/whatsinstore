import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/brand/logo.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/profile_page.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/providers/location_provider.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/utils/geo.dart';
import 'package:whats_in_store_app/widgets/location_sheet.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/widgets/request_tile.dart';

/// The Home tab: a greeting, how the person's stock checks stand, and the
/// checks themselves (answered first).
class HomePage extends StatelessWidget {
  /// Opens the Profile tab (the avatar in the corner).
  final VoidCallback? onOpenProfile;

  /// Opens Browse with this search (the "near you" counts).
  final ValueChanged<ProductQuery>? onBrowse;

  const HomePage({this.onOpenProfile, this.onBrowse, super.key});

  static const routeName = 'home';

  Future<void> _refresh(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final userId = context.read<UserProvider>().userId;
    try {
      if (userId != null) {
        await context.read<RequestProvider>().refresh(userId);
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Couldn't refresh your requests.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<UserProvider>().username;
    final requests = context.watch<RequestProvider>().userRequests;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            _Header(
              name: name,
              onOpenProfile: onOpenProfile,
              onBrowse: onBrowse,
            ),
            if (requests.isEmpty)
              const _NoRequests()
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ..._group(
                      context,
                      'Your answered checks',
                      requests,
                      (r) => r.isAnswered,
                    ),
                    ..._group(
                      context,
                      'Your checks waiting',
                      requests,
                      (r) => r.isOpen,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// A labelled group of requests, or nothing if there are none.
  List<Widget> _group(
    BuildContext context,
    String label,
    List<ListingRequest> requests,
    bool Function(UpdateRequest) belongs,
  ) {
    final items = [
      for (final r in requests)
        if (belongs(r.request)) r,
    ];
    if (items.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Text(label.toUpperCase(), style: AppText.caps()),
      ),
      for (final item in items)
        Padding(
          key: ValueKey(item.request.id),
          padding: const EdgeInsets.only(bottom: 10),
          child: RequestTile(
            item: item,
            onRequestDeleted:
                () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Request cancelled')),
                ),
          ),
        ),
    ];
  }
}

class _Header extends StatelessWidget {
  final String? name;
  final VoidCallback? onOpenProfile;
  final ValueChanged<ProductQuery>? onBrowse;

  const _Header({required this.name, this.onOpenProfile, this.onBrowse});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primaryWash,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 10,
        16,
        20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Row(
            children: [
              const SizedBox(
                height: 26,
                child: BrandLogo(variant: LogoVariant.horizontal),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Your profile',
                padding: EdgeInsets.zero,
                onPressed: onOpenProfile,
                icon: Avatar(name: name),
              ),
            ],
          ),
          Text(
            name == null ? 'Hi there' : 'Hi $name',
            style: const TextStyle(
              fontSize: 26,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: _NearYou(onBrowse: onBrowse),
          ),
        ],
      ),
    );
  }
}

/// What's happening around the person: open stock check requests, and
/// stock reported today. Each opens Browse showing them.
class _NearYou extends StatefulWidget {
  final ValueChanged<ProductQuery>? onBrowse;

  const _NearYou({this.onBrowse});

  @override
  State<_NearYou> createState() => _NearYouState();
}

class _NearYouState extends State<_NearYou> {
  static const _requested = ProductQuery(
    requestedOnly: true,
    sort: SearchSort.mostRequested,
  );
  static const _today = ProductQuery(reportedWithin: Duration(days: 1));

  Area? _area;
  Future<(int, int)>? _counts;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final area = context.watch<LocationProvider>().area;
    if (area != _area || (area != null && _counts == null)) {
      _area = area;
      _counts = area == null ? null : _load(area);
    }
  }

  Future<(int, int)> _load(Area area) async {
    final products = context.read<ProductProvider>();
    final counts = await Future.wait([
      products.count(_requested.copyWith(area: () => area)),
      products.count(_today.copyWith(area: () => area)),
    ]);
    return (counts[0], counts[1]);
  }

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    if (location.area == null) {
      return _Tile(
        icon: Icons.location_on_outlined,
        color: AppColors.primary,
        iconColor: Colors.white,
        title: location.locating ? 'Finding you...' : "See what's near you",
        subtitle: 'Choose your location or a city',
        onTap: () => showLocationSheet(context),
      );
    }
    final where =
        location.mode == LocationMode.city
            ? 'near ${location.cityName}'
            : 'near you';
    return FutureBuilder(
      future: _counts,
      builder: (context, snap) {
        String show(int? n) =>
            snap.hasError
                ? '–'
                : n == null
                ? '…'
                : n >= 100
                ? '99+'
                : '$n';
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Expanded(
                child: _Tile(
                  icon: Icons.query_stats,
                  color: AppColors.discovery,
                  title: show(snap.data?.$1),
                  subtitle: 'requests $where',
                  big: true,
                  onTap: () => widget.onBrowse?.call(_requested),
                ),
              ),
              Expanded(
                child: _Tile(
                  icon: Icons.update,
                  color: AppColors.availability,
                  title: show(snap.data?.$2),
                  subtitle: 'updates today',
                  big: true,
                  onTap: () => widget.onBrowse?.call(_today),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool big;
  final VoidCallback? onTap;

  const _Tile({
    required this.icon,
    required this.color,
    this.iconColor = AppColors.ink,
    required this.title,
    required this.subtitle,
    this.big = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: '$title $subtitle',
    excludeSemantics: true,
    child: Material(
      color: AppColors.canvas,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            spacing: 10,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: big ? 20 : 16,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.25,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (!big) const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    ),
  );
}

class _NoRequests extends StatelessWidget {
  const _NoRequests();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
    child: Column(
      spacing: 8,
      children: [
        const Icon(Icons.query_stats, size: 48, color: AppColors.primary),
        const Text(
          'No stock checks yet',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        Text(
          "Ask from any product page and you'll see the answers here.",
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
        ),
      ],
    ),
  );
}
