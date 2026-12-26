import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth, {required this._readTimezone})
    : _signedIn = ValueNotifier(_auth.currentSession != null) {
    _subscription = _auth.onAuthStateChange.listen(
      (_) => _signedIn.value = _auth.currentSession != null,
      // Supabase also reports failed token refreshes here, and keeps the
      // session when the cause was the network.
      onError: (Object error) => debugPrint('Supabase auth: $error'),
    );
  }

  final GoTrueClient _auth;
  final Future<String> Function() _readTimezone;
  final ValueNotifier<bool> _signedIn;
  late final StreamSubscription<AuthState> _subscription;

  @override
  ValueListenable<bool> get signedIn => _signedIn;

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String currency,
  }) async {
    final timezone = await _readTimezone();
    final response = await _translateFailures(
      () => _auth.signUp(
        email: email,
        password: password,
        data: {'currency': currency, 'timezone': timezone},
      ),
    );
    if (response.session == null) {
      // With email confirmation on, Supabase hides that an email is taken and
      // returns a user without identities:
      // https://supabase.com/docs/reference/javascript/auth-signup
      throw response.user?.identities?.isEmpty ?? false
          ? AuthFailure.emailInUse
          : AuthFailure.emailNotConfirmed;
    }
  }

  @override
  Future<void> logIn({required String email, required String password}) =>
      _translateFailures(
        () => _auth.signInWithPassword(email: email, password: password),
      );

  @override
  Future<void> logOut() async {
    try {
      await _auth.signOut();
    } on AuthException catch (error) {
      // Supabase removes the session from the device before it calls the
      // server, so the user is already logged out here.
      debugPrint('Supabase auth: could not end the session remotely: $error');
    }
  }

  void dispose() {
    unawaited(_subscription.cancel());
    _signedIn.dispose();
  }
}

Future<T> _translateFailures<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on AuthException catch (error) {
    final failure = _failureFor(error);
    if (failure == AuthFailure.unknown) debugPrint('Supabase auth: $error');
    throw failure;
  }
}

AuthFailure _failureFor(AuthException error) => switch (error) {
  // Supabase uses this type for 5xx responses too. Only a request that got no
  // response has no status code.
  AuthRetryableFetchException(statusCode: null) => AuthFailure.noConnection,
  AuthException(:final code) => switch (code) {
    'invalid_credentials' => AuthFailure.wrongCredentials,
    'user_already_exists' || 'email_exists' => AuthFailure.emailInUse,
    'email_not_confirmed' => AuthFailure.emailNotConfirmed,
    'email_address_invalid' || 'validation_failed' => AuthFailure.invalidEmail,
    'weak_password' => AuthFailure.weakPassword,
    'over_request_rate_limit' ||
    'over_email_send_rate_limit' => AuthFailure.tooManyAttempts,
    _ => AuthFailure.unknown,
  },
};
