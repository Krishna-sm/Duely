import 'package:flutter/foundation.dart';

abstract interface class AuthRepository {
  ValueListenable<bool> get signedIn;

  Future<void> signUp({
    required String email,
    required String password,
    required String currency,
  });

  Future<void> logIn({required String email, required String password});

  Future<void> logOut();
}

enum AuthFailure implements Exception {
  wrongCredentials('Wrong email or password. Check them and try again.'),
  emailInUse('An account with this email already exists. Log in instead.'),
  noConnection('No connection. Check your internet and try again.'),
  emailNotConfirmed('Confirm your email with the link we sent, then log in.'),
  invalidEmail('This email address was not accepted. Try another one.'),
  weakPassword('This password is too weak. Choose a stronger one.'),
  tooManyAttempts('Too many attempts. Wait a while, then try again.'),
  unknown('Something went wrong. Try again.');

  const AuthFailure(this.message);

  final String message;
}
