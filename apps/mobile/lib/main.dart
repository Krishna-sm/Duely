import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/missing_config_app.dart';
import 'core/config/supabase_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SupabaseConfig config;
  try {
    config = SupabaseConfig.fromEnvironment();
  } on MissingConfigException catch (error) {
    debugPrint('$error');
    runApp(MissingConfigApp(error: error));
    return;
  }

  await Supabase.initialize(
    url: config.url,
    publishableKey: config.publishableKey,
  );
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Duely',
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    routerConfig: ref.watch(routerProvider),
  );
}
