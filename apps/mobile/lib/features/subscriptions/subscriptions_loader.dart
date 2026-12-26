import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/error_message.dart';
import 'subscription_repository.dart';
import 'subscriptions_provider.dart';

class SubscriptionsLoader extends ConsumerWidget {
  const SubscriptionsLoader({
    super.key,
    required this.title,
    required this.builder,
  });

  final String title;
  final Widget Function(BuildContext context, SubscriptionsData data) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(
    subscriptionsProvider,
  )) {
    AsyncValue(:final value?) => builder(context, value),
    AsyncValue(isLoading: false, :final error?) => _scaffold(
      Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            ErrorMessage(
              error is SubscriptionFailure
                  ? error.message
                  : SubscriptionFailure.unknown.message,
            ),
            FilledButton(
              onPressed: () => ref.invalidate(subscriptionsProvider),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    ),
    _ => _scaffold(const CircularProgressIndicator(semanticsLabel: 'Loading')),
  };

  Widget _scaffold(Widget child) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(child: child),
  );
}
