import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import '../../core/widgets/error_message.dart';
import 'subscription.dart';
import 'subscription_repository.dart';
import 'subscriptions_loader.dart';
import 'subscriptions_provider.dart';

class SubscriptionDetailsScreen extends StatelessWidget {
  const SubscriptionDetailsScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => SubscriptionLoader(
    id: id,
    title: 'Subscription',
    builder: (data, subscription) =>
        _SubscriptionDetails(data: data, subscription: subscription),
  );
}

class _SubscriptionDetails extends ConsumerStatefulWidget {
  const _SubscriptionDetails({required this.data, required this.subscription});

  final SubscriptionsData data;
  final Subscription subscription;

  @override
  ConsumerState<_SubscriptionDetails> createState() =>
      _SubscriptionDetailsState();
}

class _SubscriptionDetailsState extends ConsumerState<_SubscriptionDetails> {
  bool _saving = false;
  SubscriptionFailure? _failure;

  Future<void> _setStatus(SubscriptionStatus status) async {
    setState(() {
      _saving = true;
      _failure = null;
    });
    SubscriptionFailure? failure;
    try {
      await ref
          .read(subscriptionsProvider.notifier)
          .setStatus(widget.subscription, status);
    } on SubscriptionFailure catch (error) {
      failure = error;
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _failure = failure;
        });
      }
    }
  }

  Future<void> _confirmArchive() async {
    final archive = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Archive ${widget.subscription.name}?'),
        content: const Text(
          'This does not cancel the real subscription. '
          'To stop being charged, cancel it with the provider.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if ((archive ?? false) && mounted) {
      await _setStatus(SubscriptionStatus.archived);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subscription = widget.subscription;
    final textTheme = Theme.of(context).textTheme;
    final formatDate = MaterialLocalizations.of(context).formatShortDate;
    final category = widget.data.categories.firstWhere(
      (category) => category.id == subscription.categoryId,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(subscription.name),
        actions: [
          if (subscription.status != SubscriptionStatus.archived)
            IconButton(
              tooltip: 'Edit subscription',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _saving
                  ? null
                  : () =>
                        context.go(AppRoutes.editSubscription(subscription.id)),
            ),
        ],
        bottom: _saving
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(semanticsLabel: 'Saving'),
              )
            : null,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              '${widget.data.currency} ${subscription.amount}',
              style: textTheme.headlineMedium,
            ),
            Text(subscription.cycle, style: textTheme.bodyLarge),
            if (_statusLabel(subscription.status) case final label?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(label, style: textTheme.titleMedium),
              ),
            const SizedBox(height: 16),
            if (_failure case final failure?)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ErrorMessage(failure.message),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _buildActions(subscription.status),
            ),
            const SizedBox(height: 24),
            _Detail(
              label: 'First payment date',
              value: formatDate(subscription.firstPaymentDate),
            ),
            if (subscription.endDate case final endDate?)
              _Detail(label: 'End date', value: formatDate(endDate)),
            _Detail(label: 'Category', value: category.name),
            _Detail(
              label: 'Payment method',
              value: subscription.paymentMethod.label,
            ),
            _Detail(
              label: 'Remind me',
              value: switch (subscription.reminderDays) {
                0 => 'On the day',
                1 => '1 day before',
                final days => '$days days before',
              },
            ),
            if (subscription.notes case final notes?)
              _Detail(label: 'Notes', value: notes),
            const SizedBox(height: 8),
            Semantics(
              header: true,
              child: Text('Payment history', style: textTheme.titleMedium),
            ),
            const SizedBox(height: 8),
            const Text('No payments yet'),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActions(SubscriptionStatus status) {
    Widget change(String label, SubscriptionStatus next) => FilledButton.tonal(
      onPressed: _saving ? null : () => _setStatus(next),
      child: Text(label),
    );
    final archive = OutlinedButton(
      onPressed: _saving ? null : _confirmArchive,
      child: const Text('Archive'),
    );
    return switch (status) {
      SubscriptionStatus.active => [
        change('Pause', SubscriptionStatus.paused),
        archive,
      ],
      SubscriptionStatus.paused => [
        change('Resume', SubscriptionStatus.active),
        archive,
      ],
      SubscriptionStatus.archived => [
        change('Restore', SubscriptionStatus.active),
      ],
    };
  }
}

String? _statusLabel(SubscriptionStatus status) => switch (status) {
  SubscriptionStatus.active => null,
  SubscriptionStatus.paused => 'Paused',
  SubscriptionStatus.archived => 'Archived',
};

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(value, style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
