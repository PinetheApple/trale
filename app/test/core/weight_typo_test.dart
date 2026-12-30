import 'package:flutter_test/flutter_test.dart';
import 'package:trale/core/weight_typo.dart';

void main() {
  test('does not ask about a weight near the closest entry', () {
    expect(findWeightTypo(81.3, reference: 81), isNull);
    expect(findWeightTypo(100, reference: 81), isNull);
    expect(findWeightTypo(60, reference: 81), isNull);
  });

  test('suggests the weight with its decimal point in place', () {
    for (final double typed in <double>[813, 8.13, 8130, 0.813]) {
      expect(
        findWeightTypo(typed, reference: 81)?.suggestion,
        closeTo(81.3, 0.001),
        reason: '$typed',
      );
    }
  });

  test('asks without a suggestion if no shifted point explains it', () {
    expect(findWeightTypo(120, reference: 81), (suggestion: null));
    expect(findWeightTypo(18.3, reference: 81), (suggestion: null));
  });

  test('without entries, asks only about weights nobody has', () {
    expect(findWeightTypo(45), isNull);
    expect(findWeightTypo(180), isNull);
    expect(findWeightTypo(813)?.suggestion, closeTo(81.3, 0.001));
    expect(findWeightTypo(8.13)?.suggestion, closeTo(81.3, 0.001));
  });
}
