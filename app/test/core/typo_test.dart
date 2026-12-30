import 'package:flutter_test/flutter_test.dart';
import 'package:trale/core/typo.dart';

void main() {
  test('does not ask about a weight near the closest entry', () {
    expect(findTypo(81.3, reference: 81), isNull);
    expect(findTypo(100, reference: 81), isNull);
    expect(findTypo(60, reference: 81), isNull);
  });

  test('suggests the weight with its decimal point in place', () {
    for (final double typed in <double>[813, 8.13, 8130, 0.813]) {
      expect(
        findTypo(typed, reference: 81)?.suggestion,
        closeTo(81.3, 0.001),
        reason: '$typed',
      );
    }
  });

  test('asks without a suggestion if no shifted point explains it', () {
    expect(findTypo(120, reference: 81), (suggestion: null));
    expect(findTypo(18.3, reference: 81), (suggestion: null));
  });

  test('without entries, asks only about weights nobody has', () {
    expect(findTypo(45), isNull);
    expect(findTypo(180), isNull);
    expect(findTypo(813)?.suggestion, closeTo(81.3, 0.001));
    expect(findTypo(8.13)?.suggestion, closeTo(81.3, 0.001));
  });
}
