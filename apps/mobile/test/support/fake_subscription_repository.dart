import 'package:autopay_manager/features/subscriptions/amount.dart';
import 'package:autopay_manager/features/subscriptions/subscription.dart';
import 'package:autopay_manager/features/subscriptions/subscription_repository.dart';

final netflix = Subscription(
  id: '10000000-0000-0000-0000-00000000000a',
  name: 'Netflix',
  amount: Amount.parse('649.10'),
  intervalCount: 1,
  intervalUnit: IntervalUnit.month,
  firstPaymentDate: DateTime(2027),
  endDate: DateTime(2027, 6, 30),
  categoryId: 1,
  paymentMethod: PaymentMethod.upi,
  reminderDays: 3,
  notes: 'Family plan',
  status: SubscriptionStatus.active,
);

class FakeSubscriptionRepository implements SubscriptionRepository {
  FakeSubscriptionRepository([List<Subscription> stored = const []])
    : stored = {for (final item in stored) item.id: item};

  Map<String, Subscription> stored;
  final saves = <Subscription>[];
  final statusChanges = <(String, SubscriptionStatus)>[];
  Future<void> Function() respond = () async {};

  @override
  Future<SubscriptionsData> load() async {
    await respond();
    return (
      currency: 'INR',
      categories: const [
        SubscriptionCategory(
          id: 1,
          name: 'Entertainment',
          icon: 'movie',
          color: 0xFF8E24AA,
        ),
        SubscriptionCategory(
          id: 5,
          name: 'Housing',
          icon: 'home',
          color: 0xFF6D4C41,
        ),
      ],
      subscriptions: stored.values.toList(),
    );
  }

  @override
  Future<void> save(Subscription subscription) async {
    saves.add(subscription);
    await respond();
    stored[subscription.id] = subscription;
  }

  @override
  Future<void> setStatus(String id, SubscriptionStatus status) async {
    statusChanges.add((id, status));
    await respond();
    stored[id] = stored[id]!.withStatus(status);
  }
}
