import 'dart:async';

import 'package:autopay_manager/features/subscriptions/subscription.dart';
import 'package:autopay_manager/features/subscriptions/subscription_form_screen.dart';
import 'package:autopay_manager/features/subscriptions/subscription_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_subscription_repository.dart';
import '../../support/pump_app.dart';

final _name = find.widgetWithText(TextFormField, 'Name');
final _amount = find.widgetWithText(TextFormField, 'Amount');
final _repeats = find.widgetWithText(TextFormField, 'Repeats every');
final _save = find.widgetWithText(FilledButton, 'Save');
final _form = find.byType(SubscriptionFormScreen);

Future<void> _openList(
  WidgetTester tester,
  FakeSubscriptionRepository repository, {
  FakeAuthRepository? auth,
}) async {
  await tester.pumpApp(
    auth ?? FakeAuthRepository(signedIn: true),
    subscriptions: repository,
  );
  await tester.tap(find.text('Subscriptions'));
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String field, String option) async {
  await tester.ensureVisible(find.text(field));
  await tester.pumpAndSettle();
  await tester.tap(find.text(field));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Future<void> _fillNewForm(WidgetTester tester) async {
  await tester.tap(find.text('Add subscription'));
  await tester.pumpAndSettle();
  await tester.enterText(_name, ' Rent ');
  await tester.enterText(_amount, '12500.10');
  await tester.enterText(_repeats, '3');
  await tester.pump();
  await _choose(tester, 'months', 'weeks');
  await _choose(tester, 'First payment date', 'OK');
  await _choose(tester, 'Category', 'Housing');
  await _choose(tester, 'Payment method', 'Bank');
}

void main() {
  testWidgets('adding a subscription saves every field and lists it', (
    tester,
  ) async {
    final repository = FakeSubscriptionRepository();
    await _openList(tester, repository);
    expect(find.text('No subscriptions yet'), findsOneWidget);

    await _fillNewForm(tester);
    await tester.tap(_save);
    await tester.pumpAndSettle();

    final saved = repository.saves.single;
    final now = DateTime.now();
    expect(saved.name, 'Rent');
    expect('${saved.amount}', '12500.10');
    expect(saved.intervalCount, 3);
    expect(saved.intervalUnit, IntervalUnit.week);
    expect(saved.firstPaymentDate, DateTime(now.year, now.month, now.day));
    expect(saved.endDate, isNull);
    expect(saved.categoryId, 5);
    expect(saved.paymentMethod, PaymentMethod.bank);
    expect(saved.reminderDays, 3);
    expect(saved.notes, isNull);

    expect(_form, findsNothing);
    expect(find.text('Rent'), findsOneWidget);
    expect(find.text('INR 12500.10'), findsOneWidget);
    expect(find.text('Every 3 weeks · Housing'), findsOneWidget);
  });

  testWidgets('editing shows the stored values and changes only the edit', (
    tester,
  ) async {
    final repository = FakeSubscriptionRepository([netflix]);
    await _openList(tester, repository);
    await tester.tap(find.text('Netflix'));
    await tester.pumpAndSettle();

    for (final value in [
      'Netflix',
      '649.10',
      'month',
      'Jan 1, 2027',
      'Jun 30, 2027',
      'Entertainment',
      'UPI',
      'Family plan',
    ]) {
      expect(
        find.descendant(of: _form, matching: find.text(value)),
        findsOneWidget,
        reason: value,
      );
    }

    await tester.enterText(_amount, '699');
    await tester.ensureVisible(find.byTooltip('Clear end date (optional)'));
    await tester.tap(find.byTooltip('Clear end date (optional)'));
    await tester.pumpAndSettle();
    await tester.tap(_save);
    await tester.pumpAndSettle();

    final saved = repository.saves.single;
    expect(saved.id, netflix.id);
    expect(saved.endDate, isNull);
    expect(saved.notes, 'Family plan');
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('INR 699.00'), findsOneWidget);
  });

  testWidgets('a failed save keeps the input and retries the same record', (
    tester,
  ) async {
    final repository = FakeSubscriptionRepository();
    await _openList(tester, repository);
    await _fillNewForm(tester);
    repository.respond = () async => throw SubscriptionFailure.noConnection;
    await tester.tap(_save);
    await tester.pumpAndSettle();

    expect(find.textContaining('No connection'), findsOneWidget);
    for (final value in [' Rent ', '12500.10', 'weeks', 'Housing', 'Bank']) {
      expect(find.text(value), findsOneWidget, reason: value);
    }

    repository.respond = () async {};
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(repository.saves, hasLength(2));
    expect(repository.stored, hasLength(1));
    expect(_form, findsNothing);
  });

  testWidgets('an empty form names each missing field and saves nothing', (
    tester,
  ) async {
    final repository = FakeSubscriptionRepository();
    await _openList(tester, repository);
    await tester.tap(find.text('Add subscription'));
    await tester.pumpAndSettle();
    await tester.enterText(_repeats, '0');
    await tester.tap(_save);
    await tester.pumpAndSettle();

    for (final message in [
      'Enter a name',
      'Enter an amount',
      'Enter 1 to 999',
      'Choose a date',
      'Choose a category',
      'Choose a payment method',
    ]) {
      expect(find.text(message), findsOneWidget, reason: message);
    }
    expect(repository.saves, isEmpty);
  });

  testWidgets('moving the first payment past the end date blocks the save', (
    tester,
  ) async {
    final repository = FakeSubscriptionRepository([netflix]);
    await _openList(tester, repository);
    await tester.tap(find.text('Netflix'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Jan 1, 2027'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to input'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.byType(TextField),
      ),
      '07/01/2027',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(_save);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('on or after the first payment'),
      findsOneWidget,
    );
    expect(repository.saves, isEmpty);

    await _choose(tester, 'Jun 30, 2027', 'OK');
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(repository.saves.single.endDate, DateTime(2027, 7));
  });

  testWidgets('a second tap while saving sends nothing, and Back waits', (
    tester,
  ) async {
    final repository = FakeSubscriptionRepository([netflix]);
    await _openList(tester, repository);
    await tester.tap(find.text('Netflix'));
    await tester.pumpAndSettle();
    final response = Completer<void>();
    repository.respond = () => response.future;

    await tester.tap(_save);
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    expect(repository.saves, hasLength(1));
    expect(_form, findsOneWidget);

    response.complete();
    await tester.pumpAndSettle();
    expect(_form, findsNothing);
  });

  testWidgets('Back asks before it drops changes', (tester) async {
    await _openList(tester, FakeSubscriptionRepository([netflix]));
    await tester.tap(find.text('Netflix'));
    await tester.pumpAndSettle();
    await tester.enterText(_name, 'Netflix 4K');
    await tester.pump();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Netflix 4K'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(_form, findsNothing);
    expect(find.text('Netflix'), findsOneWidget);
  });

  testWidgets('Back leaves an unchanged form at once', (tester) async {
    await _openList(tester, FakeSubscriptionRepository([netflix]));
    await tester.tap(find.text('Netflix'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(_form, findsNothing);
  });

  testWidgets('the list shows loading, then an error that can be retried', (
    tester,
  ) async {
    final repository = FakeSubscriptionRepository([netflix]);
    final response = Completer<void>();
    repository.respond = () => response.future;
    await tester.pumpApp(
      FakeAuthRepository(signedIn: true),
      subscriptions: repository,
    );
    await tester.tap(find.text('Subscriptions'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    response.completeError(SubscriptionFailure.noConnection);
    await tester.pumpAndSettle();
    expect(find.textContaining('No connection'), findsOneWidget);

    repository.respond = () async {};
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Netflix'), findsOneWidget);
  });

  testWidgets('the next user does not see the last user\'s subscriptions', (
    tester,
  ) async {
    final repository = FakeSubscriptionRepository([netflix]);
    final auth = FakeAuthRepository(signedIn: true);
    await _openList(tester, repository, auth: auth);
    expect(find.text('Netflix'), findsOneWidget);

    auth.signedIn.value = false;
    await tester.pumpAndSettle();
    repository.stored = {};
    auth.signedIn.value = true;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subscriptions'));
    await tester.pumpAndSettle();

    expect(find.text('Netflix'), findsNothing);
    expect(find.text('No subscriptions yet'), findsOneWidget);
  });
}
