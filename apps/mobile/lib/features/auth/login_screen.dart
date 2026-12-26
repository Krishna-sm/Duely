import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import 'auth_form.dart';
import 'auth_provider.dart';

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AuthForm(
    title: 'Log in to Duely',
    submitLabel: 'Log in',
    onSubmit: (email, password) => ref
        .read(authRepositoryProvider)
        .logIn(email: email, password: password),
    switchLabel: 'Create an account',
    onSwitch: () => context.go(AppRoutes.signUp),
  );
}
