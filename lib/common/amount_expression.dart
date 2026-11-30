import 'package:flutter/services.dart';

// A number may leave out the leading 0: ",21" is 0,21.
const _number = r'(\d+(\.\d+)?|\.\d+)';
final _expression = RegExp('^[+-]?$_number([+-]$_number)*\$');
final _term = RegExp('[+-]?$_number');

/// Cash-register entry: each charge's digits are cents, so typing 1, 2, 3
/// gives "1,23" and "1250+3" gives "12,50+0,03". Keeps only digits, + and -.
String cashierAmount(String input) => input
    .replaceAll(RegExp(r'[^\d+-]'), '')
    .replaceAllMapped(RegExp(r'\d+'), (m) {
      final digits = m[0]!.replaceFirst(RegExp('^0+'), '');
      // All zeros clears the charge, so backspacing "0,01" empties the field.
      if (digits.isEmpty) return '';
      final d = digits.padLeft(3, '0');
      return '${d.substring(0, d.length - 2)},${d.substring(d.length - 2)}';
    });

/// Applies [cashierAmount] to each keystroke, keeping the cursor at the end.
/// The keyboard's , and . keys type 00, to skip the cents.
final cashierFormatter = TextInputFormatter.withFunction((old, value) {
  final typed = value.text;
  final separator =
      typed.length == old.text.length + 1 &&
      typed.startsWith(old.text) &&
      (typed.endsWith(',') || typed.endsWith('.'));
  final text = cashierAmount(separator ? '${old.text}00' : typed);
  return TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
});

/// Sum of an amount like "12,50 + 3.2 - 1", or null if it is not valid.
/// Accepts comma or dot as decimal separator.
double? evaluateAmount(String input) {
  final text = input.replaceAll(',', '.').replaceAll(' ', '');
  if (!_expression.hasMatch(text)) return null;
  return _term
      .allMatches(text)
      .map((m) => double.parse(m.group(0)!))
      .fold<double>(0, (sum, term) => sum + term);
}
