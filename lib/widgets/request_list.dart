import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/widgets/request_tile.dart';

/// Reloads the person's stock checks (pull to refresh).
Future<void> refreshMyRequests(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final userId = context.read<UserProvider>().userId;
  try {
    if (userId != null) await context.read<RequestProvider>().refresh(userId);
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text("Couldn't refresh your requests.")),
    );
  }
}

/// When something last happened to a request: answered, else asked.
DateTime lastActivity(UpdateRequest r) => r.answeredAt ?? r.createdAt;

/// A small heading in spaced capitals, with an optional link at the right.
class SectionLabel extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;

  const SectionLabel(this.text, {this.action, this.onAction, super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 4, 0, 4),
    child: Row(
      children: [
        Expanded(child: Text(text.toUpperCase(), style: AppText.caps())),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

/// Request cards, spaced, with a note when one is cancelled.
List<Widget> requestCards(
  BuildContext context,
  Iterable<ListingRequest> items,
) => [
  for (final item in items)
    Padding(
      key: ValueKey(item.request.id),
      padding: const EdgeInsets.only(bottom: 10),
      child: RequestTile(
        item: item,
        onRequestDeleted:
            () => ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Request cancelled'))),
      ),
    ),
];

/// Said when the person hasn't asked for any stock checks.
class NoRequests extends StatelessWidget {
  const NoRequests({super.key});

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
