import 'dart:convert';

import 'package:autopay_manager/features/auth/auth_repository.dart';
import 'package:autopay_manager/features/auth/supabase_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _user = {
  'id': '00000000-0000-0000-0000-00000000000a',
  'aud': 'authenticated',
  'email': 'asha@example.com',
  'created_at': '2027-01-01T00:00:00Z',
  'app_metadata': <String, Object>{},
  'user_metadata': <String, Object>{},
};
final _session = {
  'access_token': 'access',
  'refresh_token': 'refresh',
  'token_type': 'bearer',
  'expires_in': 3600,
  'user': _user,
};

SupabaseAuthRepository _repository(
  Future<Response> Function(Request request) respond,
) {
  final client = GoTrueClient(
    url: 'http://localhost/auth/v1',
    httpClient: MockClient(respond),
    autoRefreshToken: false,
    flowType: AuthFlowType.implicit,
  );
  final repository = SupabaseAuthRepository(
    client,
    readTimezone: () async => 'America/New_York',
  );
  addTearDown(() {
    repository.dispose();
    client.dispose();
  });
  return repository;
}

Future<Response> Function(Request) _json(Object body, [int status = 200]) =>
    (_) async => Response(
      jsonEncode(body),
      status,
      headers: {'x-supabase-api-version': '2024-01-01'},
    );

Future<void> _logIn(AuthRepository repository) =>
    repository.logIn(email: 'asha@example.com', password: 'secret123');

Future<void> _signUp(AuthRepository repository) => repository.signUp(
  email: 'asha@example.com',
  password: 'secret123',
  currency: 'USD',
);

void main() {
  for (final (status, code, failure) in [
    (400, 'invalid_credentials', AuthFailure.wrongCredentials),
    (422, 'user_already_exists', AuthFailure.emailInUse),
    (422, 'email_exists', AuthFailure.emailInUse),
    (400, 'email_not_confirmed', AuthFailure.emailNotConfirmed),
    (400, 'email_address_invalid', AuthFailure.invalidEmail),
    (400, 'validation_failed', AuthFailure.invalidEmail),
    (422, 'weak_password', AuthFailure.weakPassword),
    (429, 'over_request_rate_limit', AuthFailure.tooManyAttempts),
    (429, 'over_email_send_rate_limit', AuthFailure.tooManyAttempts),
    (403, 'signup_disabled', AuthFailure.unknown),
    (500, 'unexpected_failure', AuthFailure.unknown),
  ]) {
    test('$status $code becomes ${failure.name}', () async {
      final repository = _repository(
        _json({'code': code, 'message': 'x'}, status),
      );

      await expectLater(_logIn(repository), throwsA(failure));
      await expectLater(_signUp(repository), throwsA(failure));
      expect(repository.signedIn.value, isFalse);
    });
  }

  test('a request that gets no response becomes noConnection', () async {
    final repository = _repository(
      (_) async => throw ClientException('Connection refused'),
    );

    await expectLater(_logIn(repository), throwsA(AuthFailure.noConnection));
    await expectLater(_signUp(repository), throwsA(AuthFailure.noConnection));
  });

  test('sign-up sends the currency and the device timezone', () async {
    late Map<String, dynamic> body;
    final repository = _repository((request) {
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return _json(_session)(request);
    });

    await _signUp(repository);
    await pumpEventQueue();

    expect(body['data'], {'currency': 'USD', 'timezone': 'America/New_York'});
    expect(repository.signedIn.value, isTrue);
  });

  test('sign-up without a session asks to confirm the email', () async {
    final repository = _repository(_json(_user));

    await expectLater(
      _signUp(repository),
      throwsA(AuthFailure.emailNotConfirmed),
    );
    expect(repository.signedIn.value, isFalse);
  });

  test('sign-up with a taken email that Supabase hides says so', () async {
    final repository = _repository(_json({..._user, 'identities': <Object>[]}));

    await expectLater(_signUp(repository), throwsA(AuthFailure.emailInUse));
  });

  test('logging out works without a connection', () async {
    var online = true;
    final repository = _repository(
      (request) => online
          ? _json(_session)(request)
          : throw ClientException('Connection refused'),
    );
    await _logIn(repository);
    await pumpEventQueue();
    expect(repository.signedIn.value, isTrue);

    online = false;
    await repository.logOut();
    await pumpEventQueue();

    expect(repository.signedIn.value, isFalse);
  });
}
