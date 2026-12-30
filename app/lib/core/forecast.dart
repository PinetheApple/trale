import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/weight_goal.dart';

/// When the trend reaches the goal, as far as the diary can tell.
@immutable
sealed class GoalForecast {
  const GoalForecast();
}

/// The trend is at the goal.
class ForecastReached extends GoalForecast {
  /// Creates the forecast.
  const ForecastReached();
}

/// The diary covers too few weeks to know how much the pace varies.
class ForecastTooEarly extends GoalForecast {
  /// Creates the forecast.
  const ForecastTooEarly();
}

/// The trend holds steady or moves away from the goal.
class ForecastNotHeading extends GoalForecast {
  /// Creates the forecast.
  const ForecastNotHeading();
}

/// Even the fastest pace takes longer than [maxForecastDays].
class ForecastTooFar extends GoalForecast {
  /// Creates the forecast.
  const ForecastTooFar();
}

/// The goal is reached between [earliest] and [latest] days from now.
class ForecastRange extends GoalForecast {
  /// Creates the forecast.
  const ForecastRange({required this.earliest, required this.latest});

  /// Days until the goal at the fastest likely pace.
  final int earliest;

  /// Days until the goal at the slowest likely pace; null if that pace does
  /// not get there within [maxForecastDays].
  final int? latest;
}

/// When a trend at [weight] kg that moves by [pace] kg a day enters [range].
///
/// The pace is not known better than it held lately. So the forecast covers
/// the paces within one standard deviation of [recentPaces], the paces of the
/// last weeks, around the current one, and at least [minPaceSpread] of it.
GoalForecast forecastGoal({
  required TargetRange range,
  required double weight,
  required double pace,
  required List<double> recentPaces,
}) {
  if (range.contains(weight)) {
    return const ForecastReached();
  }
  if (recentPaces.length < minForecastWeeks) {
    return const ForecastTooEarly();
  }
  if (range.timeToEnter(weight: weight, slope: pace) == null) {
    return const ForecastNotHeading();
  }
  final double distance = (weight > range.upper
      ? weight - range.upper
      : range.lower - weight);
  final double spread = max(
    _standardDeviation(recentPaces),
    minPaceSpread * pace.abs(),
  );
  final double slowest = pace.abs() - spread;
  int daysAt(double pace) => max(1, (distance / pace).ceil());
  final int earliest = daysAt(pace.abs() + spread);
  if (earliest > maxForecastDays) {
    return const ForecastTooFar();
  }
  final int? latest = slowest < minSlopeToTarget * weight
      ? null
      : daysAt(slowest);
  return ForecastRange(
    earliest: earliest,
    latest: latest == null || latest > maxForecastDays ? null : latest,
  );
}

double _standardDeviation(List<double> values) {
  final double mean =
      values.reduce((double a, double b) => a + b) / values.length;
  final double squares = values.fold(
    0,
    (double sum, double value) => sum + pow(value - mean, 2),
  );
  return sqrt(squares / (values.length - 1));
}
