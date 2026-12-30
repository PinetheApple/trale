import 'package:flutter/foundation.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/typo.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_input.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';

/// What a text typed outside the app says about a weight.
@immutable
sealed class TypedWeight {
  const TypedWeight();

  /// Reads [text] by the rules of the keypad in the log sheet: the same
  /// characters and digits, and the same question about a likely typo.
  ///
  /// [reference] is the entry in kg closest in time, null without any.
  factory TypedWeight.read(
    String text, {
    required TraleUnit unit,
    required TraleUnitPrecision precision,
    required double? reference,
  }) {
    final RulerGrid grid = RulerGrid(
      precision.ticksPerStep ?? unit.ticksPerStep,
    );
    final String? typed = _typed(_plain(text, unit), unit, grid);
    final double? value = typed == null
        ? null
        : unit.parseWeight(typed, precision, grid: grid.ticksPerStep);
    if (value == null || value <= 0) {
      return const UnreadableWeight();
    }
    final double weight = value * unit.scaling;
    final Typo? typo = findTypo(weight, reference: reference);
    return typo == null ? LikelyWeight(weight) : UnlikelyWeight(weight, typo);
  }

  /// The first digits of the scripts keyboards offer besides 0 to 9: Arabic,
  /// Persian, Devanagari, Bengali and Thai.
  static const List<int> _zeros = <int>[0x660, 0x6F0, 0x966, 0x9E6, 0xE50];

  static const int _digits = 10;

  /// [text] with 0 to 9 and a decimal point, without the [unit] behind it.
  static String _plain(String text, TraleUnit unit) {
    final StringBuffer plain = StringBuffer();
    for (final int rune in text.trim().runes) {
      final int zero = _zeros.firstWhere(
        (int zero) => rune >= zero && rune < zero + _digits,
        orElse: () => rune,
      );
      plain.write(
        zero == rune && !_zeros.contains(rune)
            ? String.fromCharCode(rune)
            : '${rune - zero}',
      );
    }
    return plain
        .toString()
        .replaceAll(RegExp('[,\u066B]'), WeightInput.point)
        .replaceFirst(RegExp('\\s*${unit.name}\$', caseSensitive: false), '');
  }

  /// [text] if the keypad can type it, null otherwise.
  static String? _typed(String text, TraleUnit unit, RulerGrid grid) {
    WeightInput input = WeightInput.startingAt(
      '',
      integerDigits: WeightInput.integerDigitsOf(maxWeightKg / unit.scaling),
      decimals: grid.decimals,
    );
    for (final String character in text.split('')) {
      if (!RegExp('[0-9.]').hasMatch(character)) {
        return null;
      }
      final WeightInput next = input.type(character);
      if (identical(next, input)) {
        return null;
      }
      input = next;
    }
    return input.text;
  }
}

/// The text is no weight, or not one that can be stored.
class UnreadableWeight extends TypedWeight {
  /// Creates the result.
  const UnreadableWeight();
}

/// A weight to store.
class LikelyWeight extends TypedWeight {
  /// Creates the result.
  const LikelyWeight(this.weight);

  /// The weight in kg.
  final double weight;
}

/// A weight to ask about first.
class UnlikelyWeight extends TypedWeight {
  /// Creates the result.
  const UnlikelyWeight(this.weight, this.typo);

  /// The weight in kg.
  final double weight;

  /// Why it is unlikely.
  final Typo typo;
}
