import 'dart:convert';

import 'package:autopay_manager/features/subscriptions/subscription.dart';
import 'package:autopay_manager/features/subscriptions/subscription_repository.dart';
import 'package:autopay_manager/features/subscriptions/supabase_subscription_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_subscription_repository.dart';

SupabaseSubscriptionRepository _repository(
  Future<Response> Function(Request request) respond, {
  Future<String?> Function()? accessToken,
}) {
  final client = SupabaseClient(
    'http://localhost',
    'test-key',
    httpClient: MockClient(respond),
    accessToken: accessToken ?? () async => 'access',
  );
  addTearDown(client.dispose);
  return SupabaseSubscriptionRepository(client, readUserId: () => 'user-a');
}

Response _json(Request request, Object body, [int status = 200]) =>
    Response(jsonEncode(body), status, request: request);

void main() {
  test('saving sends an exact amount, plain dates and the owner', () async {
    late Request sent;
    final repository = _repository((request) async {
      sent = request;
      return Response('', 201, request: request);
    });

    await repository.save(netflix);

    expect(sent.method, 'POST');
    expect(sent.url.path, '/rest/v1/subscriptions');
    expect(sent.headers['Prefer'], contains('resolution=merge-duplicates'));
    expect(jsonDecode(sent.body), {
      'id': netflix.id,
      'user_id': 'user-a',
      'name': 'Netflix',
      'amount': '649.10',
      'interval_count': 1,
      'interval_unit': 'month',
      'first_payment_date': '2027-01-01',
      'end_date': '2027-06-30',
      'category_id': 1,
      'payment_method': 'upi',
      'reminder_days': 3,
      'notes': 'Family plan',
    });
  });

  test('loading asks for the amount as text and reads every field', () async {
    final repository = _repository((request) async {
      switch (request.url.pathSegments.last) {
        case 'profiles':
          return _json(request, {'currency': 'USD'});
        case 'categories':
          return _json(request, [
            {'id': 5, 'name': 'Housing', 'icon': 'home', 'color': '#6D4C41'},
          ]);
        default:
          expect(
            request.url.queryParameters['select'],
            contains('amount::text'),
          );
          return _json(request, [
            {
              'id': 'rent',
              'name': 'Rent',
              'amount': '9999999999.99',
              'interval_count': 3,
              'interval_unit': 'week',
              'first_payment_date': '2027-01-31',
              'end_date': null,
              'category_id': 5,
              'payment_method': 'bank',
              'reminder_days': 0,
              'notes': null,
              'status': 'paused',
            },
          ]);
      }
    });

    final data = await repository.load();

    expect(data.currency, 'USD');
    expect(data.categories.single.color, 0xFF6D4C41);
    final rent = data.subscriptions.single;
    expect('${rent.amount}', '9999999999.99');
    expect(rent.intervalUnit, IntervalUnit.week);
    expect(rent.firstPaymentDate, DateTime(2027, 1, 31));
    expect(rent.endDate, isNull);
    expect(rent.paymentMethod, PaymentMethod.bank);
    expect(rent.notes, isNull);
    expect(rent.status, SubscriptionStatus.paused);
  });

  test('changing the status updates only that field of that row', () async {
    late Request sent;
    final repository = _repository((request) async {
      sent = request;
      return _json(request, {'id': netflix.id});
    });

    await repository.setStatus(netflix.id, SubscriptionStatus.archived);

    expect(sent.method, 'PATCH');
    expect(sent.url.path, '/rest/v1/subscriptions');
    expect(sent.url.queryParameters['id'], 'eq.${netflix.id}');
    expect(sent.headers['Accept'], 'application/vnd.pgrst.object+json');
    expect(jsonDecode(sent.body), {'status': 'archived'});
  });

  final failures = {
    'no response': (
      _repositoryThatThrows(ClientException('Connection refused')),
      SubscriptionFailure.noConnection,
    ),
    'a token refresh without a connection': (
      () => _repository(
        (_) async => fail('no request expected'),
        accessToken: () async => throw AuthRetryableFetchException(),
      ),
      SubscriptionFailure.noConnection,
    ),
    'an expired session': (
      () => _repository(
        (_) async => fail('no request expected'),
        accessToken: () async => throw const AuthException('expired'),
      ),
      SubscriptionFailure.unknown,
    ),
    'a refused request': (
      () => _repository(
        (request) async =>
            _json(request, {'code': '42501', 'message': 'denied'}, 403),
      ),
      SubscriptionFailure.unknown,
    ),
  };
  for (final MapEntry(key: cause, value: (create, failure))
      in failures.entries) {
    test('$cause becomes ${failure.name}', () async {
      final repository = create();
      await expectLater(repository.load(), throwsA(failure));
      await expectLater(repository.save(netflix), throwsA(failure));
      await expectLater(
        repository.setStatus(netflix.id, SubscriptionStatus.paused),
        throwsA(failure),
      );
    });
  }
}

SupabaseSubscriptionRepository Function() _repositoryThatThrows(
  Exception error,
) =>
    () => _repository((_) async => throw error);
