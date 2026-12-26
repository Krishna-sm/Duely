import 'amount.dart';

enum IntervalUnit {
  day,
  week,
  month,
  year;

  String label(int count) => count == 1 ? name : '${name}s';
}

enum PaymentMethod {
  upi('UPI'),
  card('Card'),
  cash('Cash'),
  bank('Bank');

  const PaymentMethod(this.label);

  final String label;
}

enum SubscriptionStatus { active, paused, archived }

class SubscriptionCategory {
  const SubscriptionCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });

  final int id;
  final String name;
  final String icon;
  final int color;
}

class Subscription {
  const Subscription({
    required this.id,
    required this.name,
    required this.amount,
    required this.intervalCount,
    required this.intervalUnit,
    required this.firstPaymentDate,
    required this.endDate,
    required this.categoryId,
    required this.paymentMethod,
    required this.reminderDays,
    required this.notes,
    required this.status,
  });

  final String id;
  final String name;
  final Amount amount;
  final int intervalCount;
  final IntervalUnit intervalUnit;
  final DateTime firstPaymentDate;
  final DateTime? endDate;
  final int categoryId;
  final PaymentMethod paymentMethod;
  final int reminderDays;
  final String? notes;
  final SubscriptionStatus status;

  String get cycle => intervalCount == 1
      ? 'Every ${intervalUnit.name}'
      : 'Every $intervalCount ${intervalUnit.label(intervalCount)}';

  Subscription withStatus(SubscriptionStatus status) => Subscription(
    id: id,
    name: name,
    amount: amount,
    intervalCount: intervalCount,
    intervalUnit: intervalUnit,
    firstPaymentDate: firstPaymentDate,
    endDate: endDate,
    categoryId: categoryId,
    paymentMethod: paymentMethod,
    reminderDays: reminderDays,
    notes: notes,
    status: status,
  );
}
