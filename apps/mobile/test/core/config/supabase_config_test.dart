import 'package:autopay_manager/core/config/missing_config_app.dart';
import 'package:autopay_manager/core/config/supabase_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const url = 'http://127.0.0.1:54321';
  const key = 'test-key';

  test('keeps both values when they are set', () {
    final config = SupabaseConfig(url: url, publishableKey: key);

    expect(config.url, url);
    expect(config.publishableKey, key);
  });

  final cases = [
    (url: '', key: key, missing: ['SUPABASE_URL']),
    (url: url, key: '', missing: ['SUPABASE_PUBLISHABLE_KEY']),
    (url: '', key: '', missing: ['SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY']),
  ];
  for (final (:url, :key, :missing) in cases) {
    test('names only the missing values: $missing', () {
      expect(
        () => SupabaseConfig(url: url, publishableKey: key),
        throwsA(
          isA<MissingConfigException>().having(
            (e) => e.names,
            'names',
            missing,
          ),
        ),
      );
    });
  }

  testWidgets('shows which value is missing and how to fix it', (tester) async {
    await tester.pumpWidget(
      const MissingConfigApp(error: MissingConfigException(['SUPABASE_URL'])),
    );

    expect(find.textContaining('Missing SUPABASE_URL.'), findsOneWidget);
    expect(find.textContaining('./run.sh'), findsOneWidget);
  });
}
