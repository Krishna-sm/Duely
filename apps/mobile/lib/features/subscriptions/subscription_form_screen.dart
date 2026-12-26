import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/widgets/error_message.dart';
import '../../core/widgets/submit_button.dart';
import 'amount.dart';
import 'date_form_field.dart';
import 'subscription.dart';
import 'subscription_repository.dart';
import 'subscription_rules.dart';
import 'subscriptions_loader.dart';
import 'subscriptions_provider.dart';

class SubscriptionFormScreen extends StatelessWidget {
  const SubscriptionFormScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context) {
    final title = id == null ? 'Add subscription' : 'Edit subscription';
    return SubscriptionsLoader(
      title: title,
      builder: (context, data) {
        final existing = data.subscriptions
            .where((subscription) => subscription.id == id)
            .firstOrNull;
        if (id != null && existing == null) {
          return Scaffold(
            appBar: AppBar(title: Text(title)),
            body: const Center(child: Text('Subscription not found')),
          );
        }
        return _SubscriptionForm(title: title, data: data, existing: existing);
      },
    );
  }
}

class _SubscriptionForm extends ConsumerStatefulWidget {
  const _SubscriptionForm({
    required this.title,
    required this.data,
    required this.existing,
  });

  final String title;
  final SubscriptionsData data;
  final Subscription? existing;

  @override
  ConsumerState<_SubscriptionForm> createState() => _SubscriptionFormState();
}

class _SubscriptionFormState extends ConsumerState<_SubscriptionForm> {
  final _formKey = GlobalKey<FormState>();
  late final _id = widget.existing?.id ?? const Uuid().v4();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _amount = TextEditingController(
    text: widget.existing?.amount.toString(),
  );
  late final _intervalCount = TextEditingController(
    text: '${widget.existing?.intervalCount ?? 1}',
  );
  late final _reminderDays = TextEditingController(
    text: '${widget.existing?.reminderDays ?? 3}',
  );
  late final _notes = TextEditingController(text: widget.existing?.notes);
  late var _intervalUnit = widget.existing?.intervalUnit ?? IntervalUnit.month;
  late var _firstPaymentDate = widget.existing?.firstPaymentDate;
  late var _endDate = widget.existing?.endDate;
  late var _categoryId = widget.existing?.categoryId;
  late var _paymentMethod = widget.existing?.paymentMethod;
  bool _changed = false;
  bool _saving = false;
  SubscriptionFailure? _failure;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _intervalCount.dispose();
    _reminderDays.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      await Scrollable.ensureVisible(
        invalid.first.context,
        alignment: 0.1,
        duration: const Duration(milliseconds: 200),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _failure = null;
    });
    final notes = _notes.text.trim();
    SubscriptionFailure? failure;
    try {
      await ref
          .read(subscriptionsProvider.notifier)
          .save(
            Subscription(
              id: _id,
              name: _name.text.trim(),
              amount: Amount.parse(_amount.text),
              intervalCount: int.parse(_intervalCount.text.trim()),
              intervalUnit: _intervalUnit,
              firstPaymentDate: _firstPaymentDate!,
              endDate: _endDate,
              categoryId: _categoryId!,
              paymentMethod: _paymentMethod!,
              reminderDays: int.parse(_reminderDays.text.trim()),
              notes: notes.isEmpty ? null : notes,
            ),
          );
      if (mounted) context.pop();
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

  Future<void> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if ((discard ?? false) && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title),
      actions: [
        SubmitButton(label: 'Save', submitting: _saving, onPressed: _save),
        const SizedBox(width: 16),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          if (_failure case final failure?)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
              child: ErrorMessage(failure.message),
            ),
          Expanded(
            child: AbsorbPointer(
              absorbing: _saving,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Form(
                  key: _formKey,
                  canPop: !_changed && !_saving,
                  onPopInvokedWithResult: (didPop, _) {
                    if (!didPop && !_saving) _confirmDiscard();
                  },
                  onChanged: () {
                    if (!_changed) setState(() => _changed = true);
                  },
                  child: _buildFields(),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      TextFormField(
        controller: _name,
        decoration: _decoration('Name'),
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        validator: (text) => nameError(text!),
      ),
      TextFormField(
        controller: _amount,
        decoration: _decoration('Amount')
            .copyWith(prefixText: '${widget.data.currency} '),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (text) => amountError(text!),
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Expanded(
            child: TextFormField(
              controller: _intervalCount,
              decoration: _decoration('Repeats every'),
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              validator: (text) => wholeNumberError(text!, min: 1, max: 999),
            ),
          ),
          Expanded(
            child: DropdownButtonFormField<IntervalUnit>(
              initialValue: _intervalUnit,
              isExpanded: true,
              decoration: _decoration('Period'),
              items: [
                for (final unit in IntervalUnit.values)
                  DropdownMenuItem(
                    value: unit,
                    child: Text(
                      unit.label(int.tryParse(_intervalCount.text.trim()) ?? 0),
                    ),
                  ),
              ],
              onChanged: (unit) => _intervalUnit = unit!,
            ),
          ),
        ],
      ),
      DateFormField(
        label: 'First payment date',
        initialValue: _firstPaymentDate,
        onChanged: (date) => setState(() => _firstPaymentDate = date),
        validator: (date) => date == null ? 'Choose a date' : null,
      ),
      DateFormField(
        label: 'End date (optional)',
        initialValue: _endDate,
        earliest: _firstPaymentDate,
        clearable: true,
        onChanged: (date) => _endDate = date,
        validator: (date) =>
            endDateError(date, firstPayment: _firstPaymentDate),
      ),
      DropdownButtonFormField<int>(
        initialValue: _categoryId,
        isExpanded: true,
        decoration: _decoration('Category'),
        items: [
          for (final category in widget.data.categories)
            DropdownMenuItem(value: category.id, child: Text(category.name)),
        ],
        onChanged: (id) => _categoryId = id,
        validator: (id) => id == null ? 'Choose a category' : null,
      ),
      DropdownButtonFormField<PaymentMethod>(
        initialValue: _paymentMethod,
        isExpanded: true,
        decoration: _decoration('Payment method'),
        items: [
          for (final method in PaymentMethod.values)
            DropdownMenuItem(value: method, child: Text(method.label)),
        ],
        onChanged: (method) => _paymentMethod = method,
        validator: (method) =>
            method == null ? 'Choose a payment method' : null,
      ),
      TextFormField(
        controller: _reminderDays,
        decoration: _decoration('Remind me')
            .copyWith(suffixText: 'days before'),
        keyboardType: TextInputType.number,
        validator: (text) => wholeNumberError(text!, min: 0, max: 90),
      ),
      TextFormField(
        controller: _notes,
        decoration: _decoration('Notes (optional)'),
        textCapitalization: TextCapitalization.sentences,
        minLines: 2,
        maxLines: 5,
      ),
    ],
  );
}

InputDecoration _decoration(String label) =>
    InputDecoration(labelText: label, border: const OutlineInputBorder());
