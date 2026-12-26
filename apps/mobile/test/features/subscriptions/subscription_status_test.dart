import 'dart:async';

import 'package:autopay_manager/features/subscriptions/subscription.dart';
import 'package:autopay_manager/features/subscriptions/subscription_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_subscription_repository.dart';
import '../../support/pump_app.dart';

FakeSubscriptionRepository _repositoryWith(SubscriptionStatus status) =>
    FakeSubscriptionRepository([netflix.withStatus(status)]);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openList(
  WidgetTester tester,
  FakeSubscriptionRepository repository,
) async {
  await tester.pumpApp(
    FakeAuthRepository(signedIn: true),
    subscriptions: repository,
  );
  await _tap(tester, find.text('Subscriptions'));
}

Future<void> _openDetails(
  WidgetTester tester,
  FakeSubscriptionRepository repository,
) async {
  await _openList(tester, repository);
  await _tap(tester, find.text('Netflix'));
}

void main() {
  testWidgets('details show every field and a place for payment history', (
    tester,
  ) async {
    await _openDetails(tester, _repositoryWith(SubscriptionStatus.active));

    for (final value in [
      'Netflix',
      'INR 649.10',
      'Every month',
      'Jan 1, 2027',
      'Jun 30, 2027',
      'Entertainment',
      'UPI',
      '3 days before',
      'Family plan',
      'Payment history',
    ]) {
      expect(find.text(value), findsOneWidget, reason: value);
    }
  });

  testWidgets('pause shows in the list, and resume clears it', (tester) async {
    final repository = _repositoryWith(SubscriptionStatus.active);
    await _openDetails(tester, repository);

    await _tap(tester, find.text('Pause'));
    expect(repository.stored[netflix.id]!.status, SubscriptionStatus.paused);
    expect(find.text('Paused'), findsOneWidget);
    await _tap(tester, find.byType(BackButton));
    expect(find.text('Paused · Every month · Entertainment'), findsOneWidget);

    await _tap(tester, find.text('Netflix'));
    await _tap(tester, find.text('Resume'));
    expect(repository.stored[netflix.id]!.status, SubscriptionStatus.active);
    await _tap(tester, find.byType(BackButton));
    expect(find.text('Every month · Entertainment'), findsOneWidget);
  });

  testWidgets('archive warns first, and backing out changes nothing', (
    tester,
  ) async {
    final repository = _repositoryWith(SubscriptionStatus.active);
    await _openDetails(tester, repository);

    await _tap(tester, find.text('Archive'));
    expect(
      find.textContaining('does not cancel the real subscription'),
      findsOneWidget,
    );
    expect(repository.statusChanges, isEmpty);

    await _tap(tester, find.text('Not now'));
    expect(repository.statusChanges, isEmpty);
    expect(find.text('Pause'), findsOneWidget);
  });

  testWidgets('an archived subscription leaves the list and can be restored', (
    tester,
  ) async {
    final repository = _repositoryWith(SubscriptionStatus.paused);
    await _openDetails(tester, repository);
    await _tap(tester, find.text('Archive'));
    await _tap(tester, find.widgetWithText(TextButton, 'Archive'));

    expect(repository.stored[netflix.id]!.status, SubscriptionStatus.archived);
    expect(find.text('Archived'), findsOneWidget);
    expect(find.byTooltip('Edit subscription'), findsNothing);
    await _tap(tester, find.byType(BackButton));
    expect(find.text('Netflix'), findsNothing);
    expect(find.text('All your subscriptions are archived'), findsOneWidget);

    await _tap(tester, find.byTooltip('Archived subscriptions'));
    await _tap(tester, find.text('Netflix'));
    await _tap(tester, find.text('Restore'));
    expect(repository.stored[netflix.id]!.status, SubscriptionStatus.active);

    await _tap(tester, find.byType(BackButton));
    expect(find.text('No archived subscriptions'), findsOneWidget);
    await _tap(tester, find.byType(BackButton));
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.byTooltip('Archived subscriptions'), findsNothing);
  });

  testWidgets('a failed change keeps the status and can be retried', (
    tester,
  ) async {
    final repository = _repositoryWith(SubscriptionStatus.active);
    await _openDetails(tester, repository);
    repository.respond = () async => throw SubscriptionFailure.noConnection;
    await _tap(tester, find.text('Pause'));

    expect(find.textContaining('No connection'), findsOneWidget);
    expect(find.text('Paused'), findsNothing);

    repository.respond = () async {};
    await _tap(tester, find.text('Pause'));
    expect(find.textContaining('No connection'), findsNothing);
    expect(find.text('Paused'), findsOneWidget);
  });

  testWidgets('other actions wait while a change is saving', (tester) async {
    final repository = _repositoryWith(SubscriptionStatus.active);
    await _openDetails(tester, repository);
    final response = Completer<void>();
    repository.respond = () => response.future;

    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Pause'));
    await tester.tap(find.text('Archive'));
    await tester.tap(find.byTooltip('Edit subscription'));
    await tester.pump();
    expect(repository.statusChanges, hasLength(1));
    expect(find.byType(AlertDialog), findsNothing);

    response.complete();
    await tester.pumpAndSettle();
    expect(find.text('Resume'), findsOneWidget);
  });

  testWidgets('editing a paused subscription keeps it paused', (tester) async {
    final repository = _repositoryWith(SubscriptionStatus.paused);
    await _openDetails(tester, repository);
    await _tap(tester, find.byTooltip('Edit subscription'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Name'),
      'Netflix 4K',
    );
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));

    expect(find.text('Netflix 4K'), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);
  });
}
