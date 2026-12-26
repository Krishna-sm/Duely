import 'package:autopay_manager/features/auth/auth_repository.dart';
import 'package:flutter/foundation.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({bool signedIn = false})
    : signedIn = ValueNotifier(signedIn);

  @override
  final ValueNotifier<bool> signedIn;

  final requests = <Map<String, String>>[];
  Future<void> Function() respond = () async {};

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String currency,
  }) => _handle({'email': email, 'password': password, 'currency': currency});

  @override
  Future<void> logIn({required String email, required String password}) =>
      _handle({'email': email, 'password': password});

  @override
  Future<void> logOut() async => signedIn.value = false;

  Future<void> _handle(Map<String, String> request) async {
    requests.add(request);
    await respond();
    signedIn.value = true;
  }
}
