import 'package:flutter_test/flutter_test.dart';
import 'package:trale/core/goal_draft.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';

void main() {
  group('the lowest target', () {
    test('is a BMI of 18.5, or 50 kg without a height', () {
      // 18.5 * 1.78 * 1.78 = 58.6154.
      expect(WeightGoal.lose.isTooLow(58.6, height: 178), isTrue);
      expect(WeightGoal.lose.isTooLow(58.7, height: 178), isFalse);
      expect(WeightGoal.gain.isTooLow(49.9, height: null), isTrue);
      expect(WeightGoal.gain.isTooLow(50, height: null), isFalse);
    });

    test('counts for the lower end of the range to hold', () {
      expect(WeightGoal.maintain.isTooLow(50.5, height: null), isTrue);
      expect(WeightGoal.maintain.isTooLow(50.6, height: null), isFalse);
    });

    test('is rounded up to a weight the ruler has, so it can be saved', () {
      for (final WeightGoal goal in WeightGoal.values) {
        for (final TraleUnit unit in TraleUnit.values) {
          final double step = unit.scaling / unit.ticksPerStep;
          final double lowest = goal.lowestTarget(height: 178, step: step);

          expect(goal.isTooLow(lowest, height: 178), isFalse);
          expect(goal.isTooLow(lowest - step, height: 178), isTrue);
        }
      }
    });
  });

  group('GoalSchedule', () {
    final DateTime today = DateTime(2026, 12, 14);
    final GoalStart start = (day: today, weight: 81);

    test('a pace sets the date', () {
      const GoalSchedule schedule = GoalSchedule.at(0.5);

      // 3 kg at 0.5 kg a week.
      expect(
        schedule.dateFor(78, start: start, today: today),
        DateTime(2027, 1, 25),
      );
      expect(schedule.paceFor(78, start: start, today: today), 0.5);
    });

    test('a date sets the pace, to lose and to gain', () {
      final GoalSchedule schedule = GoalSchedule.by(DateTime(2027, 1, 25));

      expect(
        schedule.paceFor(78, start: start, today: today),
        closeTo(.5, 1e-9),
      );
      expect(
        schedule.paceFor(84, start: start, today: today),
        closeTo(.5, 1e-9),
      );
    });

    test('an old start does not lead to a date in the past', () {
      final GoalStart old = (day: DateTime(2026, 6), weight: 81);
      const GoalSchedule schedule = GoalSchedule.at(0.5);

      final DateTime date = schedule.dateFor(78, start: old, today: today);

      expect(date, DateTime(2026, 12, 15));
      expect(schedule.paceFor(78, start: old, today: today), lessThan(0.5));
    });
  });
}
