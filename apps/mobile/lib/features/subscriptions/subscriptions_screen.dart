import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import 'subscription.dart';
import 'subscription_repository.dart';
import 'subscriptions_loader.dart';

const _title = 'Subscriptions';

const _categoryIcons = {
  'movie': Icons.movie,
  'bolt': Icons.bolt,
  'code': Icons.code,
  'shield': Icons.shield,
  'home': Icons.home,
  'account_balance': Icons.account_balance,
  'favorite': Icons.favorite,
};

class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      SubscriptionsLoader(title: _title, builder: _buildLoaded);

  Widget _buildLoaded(BuildContext context, SubscriptionsData data) {
    void add() => context.go(AppRoutes.newSubscription);
    if (data.subscriptions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text(_title)),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              const Text('No subscriptions yet'),
              FilledButton(
                onPressed: add,
                child: const Text('Add subscription'),
              ),
            ],
          ),
        ),
      );
    }
    final categories = {
      for (final category in data.categories) category.id: category,
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text(_title),
        actions: [
          IconButton(
            tooltip: 'Add subscription',
            icon: const Icon(Icons.add),
            onPressed: add,
          ),
        ],
      ),
      body: ListView(
        children: [
          for (final subscription in data.subscriptions)
            _SubscriptionTile(
              subscription: subscription,
              category: categories[subscription.categoryId]!,
              currency: data.currency,
            ),
        ],
      ),
    );
  }
}

class _SubscriptionTile extends StatelessWidget {
  const _SubscriptionTile({
    required this.subscription,
    required this.category,
    required this.currency,
  });

  final Subscription subscription;
  final SubscriptionCategory category;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final color = Color(category.color);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color,
        foregroundColor:
            ThemeData.estimateBrightnessForColor(color) == Brightness.dark
            ? Colors.white
            : Colors.black,
        child: Icon(_categoryIcons[category.icon] ?? Icons.category),
      ),
      title: Text(subscription.name),
      subtitle: Text('${subscription.cycle} · ${category.name}'),
      trailing: Text(
        '$currency ${subscription.amount}',
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
      onTap: () => context.go(AppRoutes.editSubscription(subscription.id)),
    );
  }
}
