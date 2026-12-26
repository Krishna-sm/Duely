import 'subscription.dart';

typedef SubscriptionsData = ({
  String currency,
  List<SubscriptionCategory> categories,
  List<Subscription> subscriptions,
});

abstract interface class SubscriptionRepository {
  Future<SubscriptionsData> load();

  Future<void> save(Subscription subscription);

  Future<void> setStatus(String id, SubscriptionStatus status);
}

enum SubscriptionFailure implements Exception {
  noConnection('No connection. Check your internet and try again.'),
  unknown('Something went wrong. Try again.');

  const SubscriptionFailure(this.message);

  final String message;
}
