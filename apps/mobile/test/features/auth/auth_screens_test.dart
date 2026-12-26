import 'dart:async';

import 'package:autopay_manager/features/auth/auth_repository.dart';
import 'package:autopay_manager/features/dashboard/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/pump_app.dart';

final _email = find.widgetWithText(TextFormField, 'Email');
final _password = find.widgetWithText(TextFormField, 'Password');
final _logIn = find.widgetWithText(FilledButton, 'Log in');
final _signUp = find.widgetWithText(FilledButton, 'Sign up');

Future<FakeAuthRepository> _openLogin(WidgetTester tester) async {
  final auth = FakeAuthRepository();
  await tester.pumpApp(auth);
  return auth;
}

Future<FakeAuthRepository> _openSignUp(WidgetTester tester) async {
  final auth = await _openLogin(tester);
  await tester.tap(find.text('Create an account'));
  await tester.pumpAndSettle();
  return auth;
}

void main() {
  testWidgets('logging in sends the trimmed email and opens Home', (
    tester,
  ) async {
    final auth = await _openLogin(tester);

    await tester.enterText(_email, ' asha@example.com ');
    await tester.enterText(_password, ' secret ');
    await tester.tap(_logIn);
    await tester.pumpAndSettle();

    expect(auth.requests, [
      {'email': 'asha@example.com', 'password': ' secret '},
    ]);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('signing up sends the chosen currency and opens Home', (
    tester,
  ) async {
    final auth = await _openSignUp(tester);

    await tester.enterText(_email, 'asha@example.com');
    await tester.enterText(_password, 'secret123');
    await tester.tap(find.text('Indian rupee (INR)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('US dollar (USD)').last);
    await tester.pumpAndSettle();
    await tester.tap(_signUp);
    await tester.pumpAndSettle();

    expect(auth.requests, [
      {'email': 'asha@example.com', 'password': 'secret123', 'currency': 'USD'},
    ]);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  for (final (failure, message) in [
    (AuthFailure.wrongCredentials, 'Wrong email or password'),
    (AuthFailure.noConnection, 'No connection'),
  ]) {
    testWidgets('login shows "$message", keeps the input and can retry', (
      tester,
    ) async {
      final auth = await _openLogin(tester);
      auth.respond = () async => throw failure;

      await tester.enterText(_email, 'asha@example.com');
      await tester.enterText(_password, 'secret123');
      await tester.tap(_logIn);
      await tester.pumpAndSettle();

      expect(find.textContaining(message), findsOneWidget);
      expect(find.text('asha@example.com'), findsOneWidget);
      expect(find.text('secret123'), findsOneWidget);

      auth.respond = () async {};
      await tester.tap(_logIn);
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  }

  testWidgets('sign-up says when the email is already in use', (tester) async {
    final auth = await _openSignUp(tester);
    auth.respond = () async => throw AuthFailure.emailInUse;

    await tester.enterText(_email, 'asha@example.com');
    await tester.enterText(_password, 'secret123');
    await tester.tap(_signUp);
    await tester.pumpAndSettle();

    expect(find.textContaining('already exists'), findsOneWidget);
  });

  testWidgets('sign-up does not turn on iOS automatic strong passwords', (
    tester,
  ) async {
    await _openSignUp(tester);

    final field = tester.widget<EditableText>(
      find.descendant(of: _password, matching: find.byType(EditableText)),
    );
    expect(field.autofillHints, isNot(contains(AutofillHints.newPassword)));
  });

  testWidgets('the eye button shows and hides the password', (tester) async {
    await _openSignUp(tester);
    bool obscured() => tester
        .widget<EditableText>(
          find.descendant(of: _password, matching: find.byType(EditableText)),
        )
        .obscureText;

    expect(obscured(), isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(obscured(), isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(obscured(), isTrue);
  });

  testWidgets('a second tap while logging in sends nothing', (tester) async {
    final auth = await _openLogin(tester);
    final response = Completer<void>();
    auth.respond = () => response.future;

    await tester.enterText(_email, 'asha@example.com');
    await tester.enterText(_password, 'secret123');
    await tester.tap(_logIn);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(auth.requests, hasLength(1));
    response.complete();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  for (final (email, password, message) in [
    ('', 'secret123', 'Enter your email'),
    ('asha', 'secret123', 'Enter an email like name@example.com'),
    ('asha@example.com', '', 'Enter a password'),
    ('asha@example.com', 'short', 'Use at least 6 characters'),
  ]) {
    testWidgets('sign-up with "$email" and "$password" asks: $message', (
      tester,
    ) async {
      final auth = await _openSignUp(tester);

      await tester.enterText(_email, email);
      await tester.enterText(_password, password);
      await tester.tap(_signUp);
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(auth.requests, isEmpty);
    });
  }
}
