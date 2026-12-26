import 'package:autopay_manager/features/auth/auth_provider.dart';
import 'package:autopay_manager/features/subscriptions/subscriptions_provider.dart';
import 'package:autopay_manager/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_auth_repository.dart';
import 'fake_subscription_repository.dart';

extension PumpApp on WidgetTester {
  Future<void> pumpApp(
    FakeAuthRepository auth, {
    FakeSubscriptionRepository? subscriptions,
  }) async {
    await pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          subscriptionRepositoryProvider.overrideWithValue(
            subscriptions ?? FakeSubscriptionRepository(),
          ),
        ],
        child: const MyApp(),
      ),
    );
    await pumpAndSettle();
  }
}
