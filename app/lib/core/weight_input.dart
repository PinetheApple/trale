import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// A weight while it is typed on the keypad of the app.
@immutable
class WeightInput {
  const WeightInput._(
    this.text, {
    required this.integerDigits,
    required this.decimals,
  }) : isUntouched = false;

  /// Starts at [text], which the first digit replaces.
  const WeightInput.startingAt(
    this.text, {
    required this.integerDigits,
    required this.decimals,
  }) : isUntouched = true;

  /// Separates the decimals.
  static const String point = '.';

  /// Digits before the decimal point that numbers up to [largest] have.
  static int integerDigitsOf(double largest) =>
      largest.floor().toString().length;

  /// What was typed so far.
  final String text;

  /// Most digits before the decimal point.
  final int integerDigits;

  /// Most digits after the decimal point.
  final int decimals;

  /// Whether nothing was typed yet.
  final bool isUntouched;

  /// The input after the key [digit], a digit or [point].
  WeightInput type(String digit) {
    final String before = isUntouched || (text == '0' && digit != point)
        ? ''
        : text;
    if (digit == point) {
      return decimals == 0 || before.contains(point)
          ? this
          : _with('${before.isEmpty ? '0' : before}$point');
    }
    final List<String> parts = '$before$digit'.split(point);
    final bool fits = parts.length == 1
        ? parts.first.length <= integerDigits
        : parts.last.length <= decimals;
    return fits ? _with('$before$digit') : this;
  }

  /// The input without its last character.
  WeightInput erase() => _with(text.substring(0, max(0, text.length - 1)));

  WeightInput _with(String text) =>
      WeightInput._(text, integerDigits: integerDigits, decimals: decimals);
}
