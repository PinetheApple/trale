import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/goal_milestones.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/milestone_plan.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_goal.dart';

const double _cmPerMetre = 100;

/// The limit that keeps a goal from leading to underweight.
extension GoalLimit on WeightGoal {
  /// Whether [target] kg leads below the limit at [height] cm; to hold a
  /// weight, the lower end of its range counts.
  bool isTooLow(double target, {required double? height}) =>
      (this == WeightGoal.maintain ? range(target).lower : target) <
      _limit(height);

  /// The lowest target in kg that is allowed at [height] cm, a multiple of
  /// [step].
  double lowestTarget({required double? height, required double step}) {
    int steps = (_limit(height) / step).floor();
    while (isTooLow(steps * step, height: height)) {
      steps++;
    }
    return steps * step;
  }

  double _limit(double? height) => height == null
      ? minTargetWithoutHeight
      : minTargetBmi * pow(height / _cmPerMetre, 2);
}

/// The day a goal starts on, and the weight in kg on it.
typedef GoalStart = ({DateTime day, double weight});

/// When a goal is to be reached: by a date, which sets the pace, or at a pace,
/// which sets the date.
@immutable
class GoalSchedule {
  /// Reaches the goal on [date].
  const GoalSchedule.by(DateTime this.date) : pace = null;

  /// Reaches the goal with [pace] kg a week, without a sign.
  const GoalSchedule.at(double this.pace) : date = null;

  /// The chosen date, null if the pace was chosen.
  final DateTime? date;

  /// The chosen pace in kg a week, null if the date was chosen.
  final double? pace;

  /// The day [target] kg is reached, never before tomorrow at a chosen pace.
  DateTime dateFor(
    double target, {
    required GoalStart start,
    required DateTime today,
  }) {
    if (date case final DateTime date) {
      return date;
    }
    final DateTime reached = _dateAtPace(target, start);
    final DateTime tomorrow = dayAfter(today, 1);
    return reached.isBefore(tomorrow) ? tomorrow : reached;
  }

  /// The pace in kg a week that reaches [target] kg on that day.
  double paceFor(
    double target, {
    required GoalStart start,
    required DateTime today,
  }) {
    final DateTime day = dateFor(target, start: start, today: today);
    if (pace case final double pace when day == _dateAtPace(target, start)) {
      return pace;
    }
    return pacePerWeek(
      target - start.weight,
      days: daysBetween(start.day, day),
    ).abs();
  }

  DateTime _dateAtPace(double target, GoalStart start) => dayAfter(
    start.day,
    ((target - start.weight).abs() / pace! * DateTime.daysPerWeek).round(),
  );
}

/// The pace a [change] in kg takes over [days], at least one.
double pacePerWeek(double change, {required int days}) =>
    change * DateTime.daysPerWeek / max(1, days);

/// Stores a goal.
extension GoalSaving on TraleNotifier {
  /// Replaces the goal by [goal] at [target] kg, begun on the day [start].
  ///
  /// To hold a weight there is no [date] and no [step] between milestones; the
  /// stored ones stay for later.
  void saveGoal(
    WeightGoal goal, {
    required double target,
    required DateTime start,
    DateTime? date,
    MilestoneStep? step,
  }) {
    weightGoal = goal;
    userTargetWeight = target;
    userTargetWeightSetDate = start;
    if (goal != WeightGoal.maintain) {
      userTargetWeightDate = date;
    }
    if (step != null) {
      milestoneStep = step;
    }
    targetWeightEnabled = true;
    MeasurementDatabase().fireStream();
    // A start in the past can have milestones behind it.
    updateMilestones().then((_) => MeasurementDatabase().fireStream());
  }

  /// Goes on without a goal, whose numbers stay stored.
  void removeGoal() {
    targetWeightEnabled = false;
    MeasurementDatabase().fireStream();
  }
}
