import 'package:flutter_test/flutter_test.dart';
import 'package:trale/core/typed_weight.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';

void main() {
  TypedWeight read(
    String text, {
    TraleUnit unit = TraleUnit.kg,
    double? reference = 81,
  }) => TypedWeight.read(
    text,
    unit: unit,
    precision: TraleUnitPrecision.unitDefault,
    reference: reference,
  );

  Matcher isLikely(double weight) => isA<LikelyWeight>().having(
    (LikelyWeight typed) => typed.weight,
    'weight',
    closeTo(weight, 1e-9),
  );

  test('reads what keyboards of all languages write', () {
    expect(read('81.3'), isLikely(81.3));
    expect(read(' 81,3 '), isLikely(81.3));
    expect(read('81,3 KG'), isLikely(81.3));
    expect(read('٨١٫٣'), isLikely(81.3));
    expect(read('८१.३'), isLikely(81.3));
    expect(read('179.2 lb', unit: TraleUnit.lb), isLikely(179.2 * 0.45359237));
  });

  test('takes nothing the keypad would not type', () {
    for (final String text in <String>[
      '',
      'eighty',
      '81.35',
      '8130',
      '81.3.1',
      '-81',
      '0',
      '179 lb',
      '80 or 81',
    ]) {
      expect(read(text), isA<UnreadableWeight>(), reason: text);
    }
  });

  test('asks about a likely typo, as the log sheet does', () {
    final TypedWeight typed = read('813', reference: 81);
    expect((typed as UnlikelyWeight).weight, 813);
    expect(typed.typo.suggestion, closeTo(81.3, 1e-9));
    expect(read('813', reference: null), isA<UnlikelyWeight>());
  });
}
