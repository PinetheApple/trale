import 'dart:math';

import 'package:trale/core/constants.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/iso_day.dart';
import 'package:trale/core/units.dart';

/// Distance between two milestones, in round numbers of every unit.
enum MilestoneStep {
  /// About a kilogram.
  small,

  /// About two kilograms.
  medium,

  /// About five kilograms.
  large,

  /// About ten kilograms.
  huge;

  /// The distance in [unit].
  double sizeIn(TraleUnit unit) => switch (unit) {
    TraleUnit.kg => const <double>[1, 2, 5, 10],
    TraleUnit.lb => const <double>[2, 5, 10, 20],
    TraleUnit.st => const <double>[0.25, 0.5, 1, 2],
  }[index];
}

/// The way to a goal in kg, from the day it was begun.
typedef GoalJourney = ({
  DateTime startDay,
  double startWeight,
  double target,

  /// Whether the way leads to a lower weight.
  bool isLosing,
});

/// A weight in kg and the day the trend reached it.
typedef ReachedWeight = ({double weight, DateTime day});

/// Whether [weight] is at [mark] or past it, in kg.
bool isPast(double weight, double mark, {required bool isLosing}) => isLosing
    ? weight <= mark + milestoneTolerance
    : weight >= mark - milestoneTolerance;

/// The weights in kg to reach on the way from [from] to [target]: the
/// multiples of [step] in between, then the target.
///
/// One closer than half a step to either end would only repeat it.
List<double> milestonesBetween({
  required double from,
  required double target,
  required double step,
}) {
  final double low = min(from, target) + step / 2 - milestoneTolerance;
  final double high = max(from, target) - step / 2 + milestoneTolerance;
  final List<double> marks = <double>[
    for (int count = (low / step).ceil(); count * step <= high; count++)
      count * step,
  ];
  return <double>[...from > target ? marks.reversed : marks, target];
}

/// The weights of [journey] still to reach after [last], in kg.
///
/// Where the reading and the trend of the first day differ, the way begins at
/// the one closer to the target: setting a goal reaches nothing.
List<double> milestonesAhead({
  required GoalJourney journey,
  required double? last,
  required double step,
  required double? trendAtStart,
}) {
  final (startDay: _, :double startWeight, :double target, :bool isLosing) =
      journey;
  final List<double> ahead = <double>[
    for (final double weight
        in last == null ? <double>[startWeight, ?trendAtStart] : <double>[last])
      if (!isPast(weight, target, isLosing: isLosing)) weight,
  ];
  return ahead.isEmpty
      ? <double>[]
      : milestonesBetween(
          from: ahead.reduce(isLosing ? min : max),
          target: target,
          step: step,
        );
}

/// The milestones the trend reaches from the start of [journey] up to [until],
/// after [last], the furthest one that is stored.
///
/// Counting goes on from there, whatever happened to the trend, the step or
/// the unit since: what was passed before stays as it was.
List<ReachedWeight> reachedMilestones({
  required GoalJourney journey,
  required ReachedWeight? last,
  required double step,
  required double? Function(DateTime day) trendOn,
  required DateTime until,
}) {
  final List<double> ahead = milestonesAhead(
    journey: journey,
    last: last?.weight,
    step: step,
    trendAtStart: trendOn(journey.startDay),
  );
  final List<ReachedWeight> reached = <ReachedWeight>[];
  for (
    DateTime day = last?.day ?? journey.startDay;
    ahead.isNotEmpty && daysBetween(day, until) >= 0;
    day = dayAfter(day, 1)
  ) {
    final double? trend = trendOn(day);
    while (trend != null &&
        ahead.isNotEmpty &&
        isPast(trend, ahead.first, isLosing: journey.isLosing)) {
      reached.add((weight: ahead.removeAt(0), day: localDay(day)));
    }
  }
  return reached;
}
