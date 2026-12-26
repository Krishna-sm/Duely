import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import 'auth_form.dart';
import 'auth_provider.dart';

const _currencies = {
  'INR': 'Indian rupee',
  'AED': 'UAE dirham',
  'AUD': 'Australian dollar',
  'CAD': 'Canadian dollar',
  'EUR': 'Euro',
  'GBP': 'British pound',
  'JPY': 'Japanese yen',
  'SGD': 'Singapore dollar',
  'USD': 'US dollar',
};

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  String _currency = _currencies.keys.first;

  @override
  Widget build(BuildContext context) => AuthForm(
    title: 'Create your account',
    submitLabel: 'Sign up',
    minPasswordLength: 6,
    extraField: DropdownButtonFormField<String>(
      initialValue: _currency,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Currency',
        border: OutlineInputBorder(),
      ),
      items: [
        for (final MapEntry(key: code, value: name) in _currencies.entries)
          DropdownMenuItem(value: code, child: Text('$name ($code)')),
      ],
      onChanged: (currency) => _currency = currency!,
    ),
    onSubmit: (email, password) => ref
        .read(authRepositoryProvider)
        .signUp(email: email, password: password, currency: _currency),
    switchLabel: 'I already have an account',
    onSwitch: () => context.go(AppRoutes.login),
  );
}
