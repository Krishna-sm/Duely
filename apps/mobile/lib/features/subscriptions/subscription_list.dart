import 'package:material_ui/material_ui.dart';

import 'subscription.dart';
import 'subscription_repository.dart';

const _categoryIcons = {
  'movie': Icons.movie,
  'bolt': Icons.bolt,
  'code': Icons.code,
  'shield': Icons.shield,
  'home': Icons.home,
  'account_balance': Icons.account_balance,
  'favorite': Icons.favorite,
};

class SubscriptionList extends StatelessWidget {
  const SubscriptionList({
    super.key,
    required this.data,
    required this.subscriptions,
    required this.onOpen,
  });

  final SubscriptionsData data;
  final List<Subscription> subscriptions;
  final ValueChanged<Subscription> onOpen;

  @override
  Widget build(BuildContext context) {
    final categories = {
      for (final category in data.categories) category.id: category,
    };
    return ListView(
      children: [
        for (final subscription in subscriptions)
          _SubscriptionTile(
            subscription: subscription,
            category: categories[subscription.categoryId]!,
            currency: data.currency,
            onTap: () => onOpen(subscription),
          ),
      ],
    );
  }
}

class _SubscriptionTile extends StatelessWidget {
  const _SubscriptionTile({
    required this.subscription,
    required this.category,
    required this.currency,
    required this.onTap,
  });

  final Subscription subscription;
  final SubscriptionCategory category;
  final String currency;
  final VoidCallback onTap;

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
      subtitle: Text(
        [
          if (subscription.status == SubscriptionStatus.paused) 'Paused',
          subscription.cycle,
          category.name,
        ].join(' · '),
      ),
      trailing: Text(
        '$currency ${subscription.amount}',
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
      onTap: onTap,
    );
  }
}
