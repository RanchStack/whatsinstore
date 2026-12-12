import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/brand/logo.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/profile_page.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/widgets/request_tile.dart';

/// The Home tab: a greeting, how the person's stock checks stand, and the
/// checks themselves (answered first).
class HomePage extends StatelessWidget {
  /// Opens the Profile tab (the avatar in the corner).
  final VoidCallback? onOpenProfile;

  const HomePage({this.onOpenProfile, super.key});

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
    final waiting = requests.where((r) => r.request.isOpen).length;
    final answered = requests.where((r) => r.request.isAnswered).length;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            _Header(
              name: name,
              waiting: waiting,
              answered: answered,
              onOpenProfile: onOpenProfile,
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
                      'Answered',
                      requests,
                      (r) => r.isAnswered,
                    ),
                    ..._group(
                      context,
                      'Waiting for a check',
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
  final int waiting;
  final int answered;
  final VoidCallback? onOpenProfile;

  const _Header({
    required this.name,
    required this.waiting,
    required this.answered,
    this.onOpenProfile,
  });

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
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Expanded(
                    child: _Count(
                      count: waiting,
                      label: 'waiting for a check',
                      icon: Icons.query_stats,
                      color: AppColors.discovery,
                    ),
                  ),
                  Expanded(
                    child: _Count(
                      count: answered,
                      label: 'answered this week',
                      icon: Icons.check_rounded,
                      color: AppColors.availability,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  final int count;
  final String label;
  final IconData icon;
  final Color color;

  const _Count({
    required this.count,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$count $label',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(16),
      ),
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
            child: Icon(icon, size: 20, color: AppColors.ink),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 20,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.25,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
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
