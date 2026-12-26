class SupabaseConfig {
  SupabaseConfig({required this.url, required this.publishableKey}) {
    final missing = [
      if (url.isEmpty) 'SUPABASE_URL',
      if (publishableKey.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
    ];
    if (missing.isNotEmpty) throw MissingConfigException(missing);
  }

  factory SupabaseConfig.fromEnvironment() => SupabaseConfig(
    url: const String.fromEnvironment('SUPABASE_URL'),
    publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  final String url;
  final String publishableKey;
}

class MissingConfigException implements Exception {
  const MissingConfigException(this.names);

  final List<String> names;

  @override
  String toString() =>
      'Missing ${names.join(' and ')}.\n\n'
      'Fill in apps/mobile/.env, then run ./run.sh from the repo root.';
}
