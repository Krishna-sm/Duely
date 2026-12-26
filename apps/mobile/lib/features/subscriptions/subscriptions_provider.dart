import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'subscription.dart';
import 'subscription_repository.dart';
import 'supabase_subscription_repository.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  final client = Supabase.instance.client;
  return SupabaseSubscriptionRepository(
    client,
    readUserId: () => client.auth.currentUser!.id,
  );
});

final subscriptionsProvider =
    AsyncNotifierProvider.autoDispose<SubscriptionsNotifier, SubscriptionsData>(
      SubscriptionsNotifier.new,
      retry: (_, _) => null,
    );

class SubscriptionsNotifier extends AsyncNotifier<SubscriptionsData> {
  @override
  Future<SubscriptionsData> build() async {
    final data = await ref.watch(subscriptionRepositoryProvider).load();
    return _withSubscriptions(data, data.subscriptions);
  }

  Future<void> save(Subscription subscription) async {
    await ref.read(subscriptionRepositoryProvider).save(subscription);
    if (ref.mounted) _replace(subscription);
  }

  Future<void> setStatus(
    Subscription subscription,
    SubscriptionStatus status,
  ) async {
    await ref
        .read(subscriptionRepositoryProvider)
        .setStatus(subscription.id, status);
    if (ref.mounted) _replace(subscription.withStatus(status));
  }

  void _replace(Subscription subscription) {
    final data = state.requireValue;
    state = AsyncData(
      _withSubscriptions(data, [
        ...data.subscriptions.where((other) => other.id != subscription.id),
        subscription,
      ]),
    );
  }
}

SubscriptionsData _withSubscriptions(
  SubscriptionsData data,
  List<Subscription> subscriptions,
) => (
  currency: data.currency,
  categories: data.categories,
  subscriptions: [...subscriptions]
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
);
