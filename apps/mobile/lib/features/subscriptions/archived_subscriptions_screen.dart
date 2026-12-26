import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import 'subscription.dart';
import 'subscription_list.dart';
import 'subscriptions_loader.dart';

const _title = 'Archived';

class ArchivedSubscriptionsScreen extends StatelessWidget {
  const ArchivedSubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) => SubscriptionsLoader(
    title: _title,
    builder: (context, data) {
      final archived = [
        for (final subscription in data.subscriptions)
          if (subscription.status == SubscriptionStatus.archived) subscription,
      ];
      return Scaffold(
        appBar: AppBar(title: const Text(_title)),
        body: archived.isEmpty
            ? const Center(child: Text('No archived subscriptions'))
            : SubscriptionList(
                data: data,
                subscriptions: archived,
                onOpen: (subscription) =>
                    context.push(AppRoutes.subscription(subscription.id)),
              ),
      );
    },
  );
}
