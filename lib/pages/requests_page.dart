import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/widgets/request_list.dart';

/// The Requests tab: every stock check the person is waiting on, and the
/// ones answered this week (first).
class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final requests = context.watch<RequestProvider>().userRequests;
    final answered = [
      for (final r in requests)
        if (r.request.isAnswered) r,
    ];
    final waiting = [
      for (final r in requests)
        if (r.request.isOpen) r,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Your stock checks')),
      body: RefreshIndicator(
        onRefresh: () => refreshMyRequests(context),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
          children: [
            if (requests.isEmpty) const NoRequests(),
            if (answered.isNotEmpty) ...[
              const SectionLabel('Answered this week'),
              ...requestCards(context, answered),
            ],
            if (waiting.isNotEmpty) ...[
              const SectionLabel('Waiting for a check'),
              ...requestCards(context, waiting),
            ],
          ],
        ),
      ),
    );
  }
}
