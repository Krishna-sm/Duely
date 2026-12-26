import 'amount.dart';

String? nameError(String text) => text.trim().isEmpty ? 'Enter a name' : null;

String? amountError(String text) {
  if (text.trim().isEmpty) return 'Enter an amount';
  final amount = Amount.tryParse(text);
  if (amount == null) return 'Enter an amount like 649.10';
  if (amount.isZero) return 'Enter an amount above zero';
  return null;
}

String? wholeNumberError(String text, {required int min, required int max}) {
  final number = int.tryParse(text.trim());
  return number == null || number < min || number > max
      ? 'Enter $min to $max'
      : null;
}

String? endDateError(DateTime? endDate, {required DateTime? firstPayment}) =>
    endDate != null && firstPayment != null && endDate.isBefore(firstPayment)
    ? 'Choose a date on or after the first payment'
    : null;
