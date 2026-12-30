import 'package:flutter_test/flutter_test.dart';
import 'package:trale/core/body_history.dart';
import 'package:trale/core/body_measurement.dart';

void main() {
  group('BodyUnit', () {
    test('writes and reads centimetres', () {
      expect(BodyUnit.centimetre.format(88.5), '88.5');
      expect(BodyUnit.centimetre.format(101), '101.0');
      expect(BodyUnit.centimetre.parse('88,5'), 88.5);
    });

    test('stores inches as centimetres and gives them back as typed', () {
      expect(BodyUnit.inch.parse('10'), closeTo(25.4, 1e-9));
      for (int quarters = 4 * 5; quarters < 4 * 100; quarters++) {
        final String typed = (quarters / 4).toStringAsFixed(2);
        final double stored = BodyUnit.inch.parse(typed)!;
        expect(double.parse(BodyUnit.inch.format(stored)), quarters / 4);
      }
      expect(BodyUnit.inch.format(34.5 * 2.54), '34.5');
      expect(BodyUnit.inch.format(34.75 * 2.54), '34.75');
    });

    test('reads nothing that is not a number', () {
      expect(BodyUnit.percent.parse(''), isNull);
      expect(BodyUnit.percent.parse('.'), isNull);
      expect(BodyUnit.percent.parse('2.2.4'), isNull);
    });
  });

  group('recentChange', () {
    BodyMeasurement waist(double value, int month, int day) => BodyMeasurement(
      part: BodyPart.waist,
      value: value,
      day: DateTime(2026, month, day),
    );

    test('compares with the entry closest to a month before', () {
      final BodyChange change = recentChange(<BodyMeasurement>[
        waist(88.5, 12, 12),
        waist(89, 11, 28),
        waist(90, 11, 14),
        waist(91, 10, 31),
      ])!;
      expect(change, (change: -1.5, since: null));
    });

    test('names the day of the entry before without one from then', () {
      final BodyChange change = recentChange(<BodyMeasurement>[
        waist(88.5, 12, 12),
        waist(94, 7, 4),
      ])!;
      expect(change, (change: -5.5, since: DateTime.utc(2026, 7, 4)));
      expect(recentChange(<BodyMeasurement>[waist(88.5, 12, 12)]), isNull);
    });
  });
}
