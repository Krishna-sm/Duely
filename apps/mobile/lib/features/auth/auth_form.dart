import 'package:material_ui/material_ui.dart';

import 'auth_repository.dart';

class AuthForm extends StatefulWidget {
  const AuthForm({
    super.key,
    required this.title,
    required this.submitLabel,
    required this.onSubmit,
    required this.switchLabel,
    required this.onSwitch,
    this.minPasswordLength = 1,
    this.extraField,
  });

  final String title;
  final String submitLabel;
  final Future<void> Function(String email, String password) onSubmit;
  final String switchLabel;
  final VoidCallback onSwitch;
  final int minPasswordLength;
  final Widget? extraField;

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _submitting = false;
  bool _passwordVisible = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  String? _emailError(String? value) {
    final email = value!.trim();
    if (email.isEmpty) return 'Enter your email';
    if (!RegExp(r'^\S+@\S+$').hasMatch(email)) {
      return 'Enter an email like name@example.com';
    }
    return null;
  }

  String? _passwordError(String? value) {
    if (value!.isEmpty) return 'Enter a password';
    if (value.length < widget.minPasswordLength) {
      return 'Use at least ${widget.minPasswordLength} characters';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) {
      final invalid = _emailError(_email.text) != null
          ? _emailFocus
          : _passwordFocus;
      invalid.requestFocus();
      return;
    }
    setState(() {
      _submitting = true;
      _failure = null;
    });
    AuthFailure? failure;
    try {
      await widget.onSubmit(_email.text.trim(), _password.text);
    } on AuthFailure catch (error) {
      failure = error;
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
          _failure = failure;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          widget.title,
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                      TextFormField(
                        controller: _email,
                        focusNode: _emailFocus,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        autocorrect: false,
                        validator: _emailError,
                      ),
                      TextFormField(
                        controller: _password,
                        focusNode: _passwordFocus,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            tooltip: _passwordVisible
                                ? 'Hide password'
                                : 'Show password',
                            icon: Icon(
                              _passwordVisible
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                            onPressed: () => setState(
                              () => _passwordVisible = !_passwordVisible,
                            ),
                          ),
                        ),
                        obscureText: !_passwordVisible,
                        textInputAction: TextInputAction.done,
                        // On sign-up too: AutofillHints.newPassword turns on
                        // iOS automatic strong passwords, which made this field
                        // keep only the last typed character (Flutter 3.50.4,
                        // iOS 27 simulator).
                        autofillHints: const [AutofillHints.password],
                        validator: _passwordError,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      ?widget.extraField,
                      if (_failure case final failure?)
                        Semantics(
                          liveRegion: true,
                          child: Row(
                            spacing: 8,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: theme.colorScheme.error,
                              ),
                              Expanded(
                                child: Text(
                                  failure.message,
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  semanticsLabel: widget.submitLabel,
                                ),
                              )
                            : Text(widget.submitLabel),
                      ),
                      TextButton(
                        onPressed: _submitting ? null : widget.onSwitch,
                        child: Text(widget.switchLabel),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
