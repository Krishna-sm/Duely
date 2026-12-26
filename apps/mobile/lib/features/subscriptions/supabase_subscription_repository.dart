import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'amount.dart';
import 'subscription.dart';
import 'subscription_repository.dart';

const _requestTimeout = Duration(seconds: 15);

class SupabaseSubscriptionRepository implements SubscriptionRepository {
  SupabaseSubscriptionRepository(this._client, {required this._readUserId});

  // PostgREST sends numeric as a JSON number, which Dart reads as a double.
  // Casting to text keeps it exact:
  // https://docs.postgrest.org/en/stable/references/api/tables_views.html#casting-columns
  static const _columns =
      'id, name, amount::text, interval_count, interval_unit, '
      'first_payment_date, end_date, category_id, payment_method, '
      'reminder_days, notes, status';

  final SupabaseClient _client;
  final String Function() _readUserId;

  @override
  Future<SubscriptionsData> load() => _translateFailures(() async {
    final (profile, categories, subscriptions) = await (
      _client
          .from('profiles')
          .select('currency')
          .single()
          .retry(enabled: false, requestTimeout: _requestTimeout),
      _client
          .from('categories')
          .select('id, name, icon, color')
          .order('id', ascending: true)
          .retry(enabled: false, requestTimeout: _requestTimeout),
      _client
          .from('subscriptions')
          .select(_columns)
          .retry(enabled: false, requestTimeout: _requestTimeout),
    ).wait;
    return (
      currency: profile['currency'] as String,
      categories: categories.map(_categoryFrom).toList(),
      subscriptions: subscriptions.map(_subscriptionFrom).toList(),
    );
  });

  @override
  Future<void> save(Subscription subscription) => _translateFailures(
    () => _client
        .from('subscriptions')
        .upsert({
          'id': subscription.id,
          'user_id': _readUserId(),
          'name': subscription.name,
          'amount': '${subscription.amount}',
          'interval_count': subscription.intervalCount,
          'interval_unit': subscription.intervalUnit.name,
          'first_payment_date': _dateText(subscription.firstPaymentDate),
          'end_date': switch (subscription.endDate) {
            final date? => _dateText(date),
            null => null,
          },
          'category_id': subscription.categoryId,
          'payment_method': subscription.paymentMethod.name,
          'reminder_days': subscription.reminderDays,
          'notes': subscription.notes,
        })
        .retry(enabled: false, requestTimeout: _requestTimeout),
  );

  @override
  Future<void> setStatus(String id, SubscriptionStatus status) =>
      _translateFailures(
        () => _client
            .from('subscriptions')
            .update({'status': status.name})
            .eq('id', id)
            .select('id')
            .single()
            .retry(enabled: false, requestTimeout: _requestTimeout),
      );
}

String _dateText(DateTime date) => date.toIso8601String().substring(0, 10);

SubscriptionCategory _categoryFrom(Map<String, dynamic> row) =>
    SubscriptionCategory(
      id: row['id'] as int,
      name: row['name'] as String,
      icon: row['icon'] as String,
      color: int.parse('FF${(row['color'] as String).substring(1)}', radix: 16),
    );

Subscription _subscriptionFrom(Map<String, dynamic> row) => Subscription(
  id: row['id'] as String,
  name: row['name'] as String,
  amount: Amount.parse(row['amount'] as String),
  intervalCount: row['interval_count'] as int,
  intervalUnit: IntervalUnit.values.byName(row['interval_unit'] as String),
  firstPaymentDate: DateTime.parse(row['first_payment_date'] as String),
  endDate: switch (row['end_date']) {
    final String date => DateTime.parse(date),
    _ => null,
  },
  categoryId: row['category_id'] as int,
  paymentMethod: PaymentMethod.values.byName(row['payment_method'] as String),
  reminderDays: row['reminder_days'] as int,
  notes: row['notes'] as String?,
  status: SubscriptionStatus.values.byName(row['status'] as String),
);

Future<T> _translateFailures<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on ParallelWaitError<
    Object?,
    (AsyncError?, AsyncError?, AsyncError?)
  > catch (error) {
    final (profile, categories, subscriptions) = error.errors;
    throw _failureFor((profile ?? categories ?? subscriptions)!.error);
  } on Exception catch (error) {
    throw _failureFor(error);
  }
}

SubscriptionFailure _failureFor(Object error) {
  switch (error) {
    case ClientException() ||
        TimeoutException() ||
        AuthRetryableFetchException(statusCode: null):
      return SubscriptionFailure.noConnection;
    default:
      debugPrint('Supabase subscriptions: $error');
      return SubscriptionFailure.unknown;
  }
}
