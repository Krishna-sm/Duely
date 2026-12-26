import 'package:autopay_manager/features/subscriptions/amount.dart';
import 'package:autopay_manager/features/subscriptions/subscription_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (text, exact) in [
    ('649.10', '649.10'),
    ('649.1', '649.10'),
    ('649', '649.00'),
    ('649.', '649.00'),
    (' 0.05 ', '0.05'),
    ('649,10', '649.10'),
    ('1,299', '1299.00'),
    ('1,299.50', '1299.50'),
    ('1,20,000', '120000.00'),
    ('9999999999.99', '9999999999.99'),
  ]) {
    test('the amount "$text" is exactly $exact', () {
      expect(Amount.parse(text).toString(), exact);
      expect(amountError(text), isNull);
    });
  }

  for (final text in [
    '',
    ' ',
    'abc',
    '-5',
    '0',
    '0.00',
    '0.001',
    '649.105',
    '1.299,50',
    '1,2,3',
    '10000000000',
    '99999999999999999999999',
  ]) {
    test('the amount "$text" is refused', () {
      expect(amountError(text), isNotNull);
    });
  }

  test('a name is required', () {
    expect(nameError(''), isNotNull);
    expect(nameError('  '), isNotNull);
    expect(nameError('Netflix'), isNull);
  });

  test('a whole number must be inside its limits', () {
    for (final text in ['', '0', '-1', '1.5', 'x', '1000']) {
      expect(wholeNumberError(text, min: 1, max: 999), isNotNull, reason: text);
    }
    for (final text in ['1', ' 3 ', '999']) {
      expect(wholeNumberError(text, min: 1, max: 999), isNull, reason: text);
    }
  });

  test('an end date may not be before the first payment', () {
    final first = DateTime(2027, 1, 10);
    expect(endDateError(DateTime(2027, 1, 9), firstPayment: first), isNotNull);
    expect(endDateError(first, firstPayment: first), isNull);
    expect(endDateError(DateTime(2027, 1, 11), firstPayment: first), isNull);
    expect(endDateError(null, firstPayment: first), isNull);
  });
}
