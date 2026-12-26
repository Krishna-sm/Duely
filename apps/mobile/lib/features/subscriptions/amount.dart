import 'package:flutter/foundation.dart';

@immutable
class Amount {
  const Amount._(this._hundredths);

  static const _maxHundredths = 999999999999;
  static final _plain = RegExp(r'^(\d+)(?:[.,](\d{0,2}))?$');
  static final _grouped = RegExp(
    r'^(\d{1,3}(?:,\d{2,3})*,\d{3})(?:\.(\d{0,2}))?$',
  );

  final int _hundredths;

  bool get isZero => _hundredths == 0;

  static Amount? tryParse(String text) {
    final trimmed = text.trim();
    final match = _grouped.firstMatch(trimmed) ?? _plain.firstMatch(trimmed);
    if (match == null) return null;
    final whole = match[1]!.replaceAll(',', '');
    final fraction = (match[2] ?? '').padRight(2, '0');
    final hundredths = int.tryParse('$whole$fraction');
    if (hundredths == null || hundredths > _maxHundredths) return null;
    return Amount._(hundredths);
  }

  static Amount parse(String text) =>
      tryParse(text) ?? (throw FormatException('Not an amount', text));

  @override
  String toString() {
    final digits = '$_hundredths'.padLeft(3, '0');
    final split = digits.length - 2;
    return '${digits.substring(0, split)}.${digits.substring(split)}';
  }

  @override
  bool operator ==(Object other) =>
      other is Amount && other._hundredths == _hundredths;

  @override
  int get hashCode => _hundredths.hashCode;
}
