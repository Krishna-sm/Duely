import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'supabase_config.dart';

class MissingConfigApp extends StatelessWidget {
  const MissingConfigApp({super.key, required this.error});

  final MissingConfigException error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Duely',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Text('$error'),
            ),
          ),
        ),
      ),
    );
  }
}
