import 'package:trale/core/date_words.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_goal.dart';

/// Where the goal says the weight should be.
extension GoalPlan on MeasurementStats {
  /// Return the target-weight reference value [kg] for a given day
  ///
  /// * Before [setDate]: constant at [targetWeight].
  /// * Between [setDate] and [targetDate]: linear from [setWeight] to
  ///   [targetWeight].
  /// * After [targetDate]: constant at [targetWeight].
  /// * Maintain goal: constant at [targetWeight], the centre of its range.
  double? referenceAtDay(DateTime day) {
    final TraleNotifier notifier = TraleNotifier();
    final double? targetWeight = notifier.effectiveTargetWeight;
    if (targetWeight == null) {
      return null;
    }

    final DateTime? targetDate = notifier.effectiveTargetWeightDate;
    if (targetDate == null) {
      return targetWeight;
    }

    final DateTime? setDate = notifier.userTargetWeightSetDate;
    final double? setWeight = notifier.userTargetWeightSetWeight;
    if (setDate == null || setWeight == null) {
      return targetWeight;
    }

    final DateTime d = DateTime(day.year, day.month, day.day);
    final DateTime sd = DateTime(setDate.year, setDate.month, setDate.day);
    final DateTime td = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
    );

    // Before setDate or after targetDate -> constant at targetWeight
    if (d.compareTo(sd) <= 0 || d.compareTo(td) >= 0) {
      return targetWeight;
    }

    // Between setDate and targetDate -> linear interpolation
    final int totalDays = td.difference(sd).inDays;
    final int elapsedDays = d.difference(sd).inDays;
    return setWeight + (targetWeight - setWeight) * (elapsedDays / totalDays);
  }

  /// The days the plan leads from and to, null without a target and its date.
  ({DateTime from, DateTime to})? get planDates {
    final TraleNotifier notifier = TraleNotifier();
    final DateTime? from = notifier.userTargetWeightSetDate;
    final DateTime? to = notifier.effectiveTargetWeightDate;
    return notifier.effectiveTargetWeight == null || from == null || to == null
        ? null
        : (from: from, to: to);
  }

  /// Weight [kg] the plan has for [day]: from the weight at its start straight
  /// to the target; null before the start and without a plan.
  double? plannedWeightOn(DateTime day) {
    final DateTime? start = planDates?.from;
    if (start == null || daysBetween(start, day) < 0) {
      return null;
    }
    return daysBetween(start, day) == 0
        ? TraleNotifier().userTargetWeightSetWeight
        : referenceAtDay(day);
  }

  /// Share of the way from the weight the target was set at to the target
  /// that the trend has covered, from 0 to 1; null for the maintain goal and
  /// without a target.
  double? get targetProgress {
    final TraleNotifier notifier = TraleNotifier();
    final double? target = notifier.effectiveTargetWeight;
    final double? start = notifier.userTargetWeightSetWeight;
    final double? weight = weightToday;
    if (notifier.weightGoal == WeightGoal.maintain ||
        target == null ||
        start == null ||
        weight == null ||
        start == target) {
      return null;
    }
    return ((start - weight) / (start - target)).clamp(0, 1);
  }
}
