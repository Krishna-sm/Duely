import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'supabase_auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final repository = SupabaseAuthRepository(
    Supabase.instance.client.auth,
    readTimezone: () async =>
        (await FlutterTimezone.getLocalTimezone()).identifier,
  );
  ref.onDispose(repository.dispose);
  return repository;
});
