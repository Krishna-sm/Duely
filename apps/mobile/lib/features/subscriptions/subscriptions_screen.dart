import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import 'subscription.dart';
import 'subscription_list.dart';
import 'subscription_repository.dart';
import 'subscriptions_loader.dart';

const _title = 'Subscriptions';

class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      SubscriptionsLoader(title: _title, builder: _buildLoaded);

  Widget _buildLoaded(BuildContext context, SubscriptionsData data) {
    void add() => context.go(AppRoutes.newSubscription);
    final current = [
      for (final subscription in data.subscriptions)
        if (subscription.status != SubscriptionStatus.archived) subscription,
    ];
    final hasArchived = current.length < data.subscriptions.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text(_title),
        actions: [
          if (hasArchived)
            IconButton(
              tooltip: 'Archived subscriptions',
              icon: const Icon(Icons.archive_outlined),
              onPressed: () => context.go(AppRoutes.archivedSubscriptions),
            ),
          if (current.isNotEmpty)
            IconButton(
              tooltip: 'Add subscription',
              icon: const Icon(Icons.add),
              onPressed: add,
            ),
        ],
      ),
      body: current.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  Text(
                    hasArchived
                        ? 'All your subscriptions are archived'
                        : 'No subscriptions yet',
                  ),
                  FilledButton(
                    onPressed: add,
                    child: const Text('Add subscription'),
                  ),
                ],
              ),
            )
          : SubscriptionList(
              data: data,
              subscriptions: current,
              onOpen: (subscription) =>
                  context.go(AppRoutes.subscription(subscription.id)),
            ),
    );
  }
}
