import 'package:autopay_manager/core/router/app_router.dart';
import 'package:autopay_manager/core/router/app_routes.dart';
import 'package:autopay_manager/features/auth/auth_provider.dart';
import 'package:autopay_manager/features/auth/login_screen.dart';
import 'package:autopay_manager/features/auth/sign_up_screen.dart';
import 'package:autopay_manager/features/calendar/calendar_screen.dart';
import 'package:autopay_manager/features/dashboard/home_screen.dart';
import 'package:autopay_manager/features/settings/settings_screen.dart';
import 'package:autopay_manager/features/subscriptions/archived_subscriptions_screen.dart';
import 'package:autopay_manager/features/subscriptions/subscription_details_screen.dart';
import 'package:autopay_manager/features/subscriptions/subscription_form_screen.dart';
import 'package:autopay_manager/features/subscriptions/subscriptions_screen.dart';
import 'package:autopay_manager/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/pump_app.dart';

const _protectedScreens = {
  AppRoutes.home: HomeScreen,
  AppRoutes.subscriptions: SubscriptionsScreen,
  AppRoutes.newSubscription: SubscriptionFormScreen,
  AppRoutes.archivedSubscriptions: ArchivedSubscriptionsScreen,
  '/subscriptions/:id': SubscriptionDetailsScreen,
  '/subscriptions/:id/edit': SubscriptionFormScreen,
  AppRoutes.calendar: CalendarScreen,
  AppRoutes.settings: SettingsScreen,
};

GoRouter _router(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MyApp)))
        .read(routerProvider);

void main() {
  test('every route is either open to signed-out users or tested here', () {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      ],
    );
    addTearDown(container.dispose);

    final paths = <String>{};
    void collect(List<RouteBase> routes, String parent) {
      for (final route in routes) {
        final path = route is GoRoute
            ? '$parent/${route.path}'.replaceAll(RegExp('/+'), '/')
            : parent;
        if (route is GoRoute) paths.add(path);
        collect(route.routes, path);
      }
    }

    collect(container.read(routerProvider).configuration.routes, '');
    expect(paths, {
      AppRoutes.login,
      AppRoutes.signUp,
      ..._protectedScreens.keys,
    });
  });

  for (final MapEntry(key: path, value: screen) in _protectedScreens.entries) {
    testWidgets('signed out, $path shows login', (tester) async {
      await tester.pumpApp(FakeAuthRepository());

      _router(tester).go(path);
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(screen, skipOffstage: false), findsNothing);
    });

    testWidgets('signed in, $path opens', (tester) async {
      await tester.pumpApp(FakeAuthRepository(signedIn: true));

      _router(tester).go(path);
      await tester.pumpAndSettle();

      expect(find.byType(screen), findsOneWidget);
    });

    testWidgets('the session ending on $path shows login', (tester) async {
      final auth = FakeAuthRepository(signedIn: true);
      await tester.pumpApp(auth);
      _router(tester).go(path);
      await tester.pumpAndSettle();

      auth.signedIn.value = false;
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(screen, skipOffstage: false), findsNothing);
    });
  }

  for (final path in [AppRoutes.login, AppRoutes.signUp]) {
    testWidgets('signed in, $path shows Home', (tester) async {
      await tester.pumpApp(FakeAuthRepository(signedIn: true));

      _router(tester).go(path);
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });
  }

  testWidgets('a signed-out user can move between login and sign-up', (
    tester,
  ) async {
    await tester.pumpApp(FakeAuthRepository());

    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);

    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('the bottom bar opens each tab', (tester) async {
    await tester.pumpApp(FakeAuthRepository(signedIn: true));

    for (final (label, screen) in [
      ('Subscriptions', SubscriptionsScreen),
      ('Calendar', CalendarScreen),
      ('Home', HomeScreen),
    ]) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(screen), findsOneWidget);
    }
  });

  testWidgets('a user can log out from Settings', (tester) async {
    await tester.pumpApp(FakeAuthRepository(signedIn: true));

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
