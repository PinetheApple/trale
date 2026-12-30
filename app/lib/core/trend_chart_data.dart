import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/measurement_stats.dart';

/// A point of the chart: days after its start, and a weight.
typedef ChartPoint = ({double day, double weight});

/// What a chart of the trend draws, in the unit of the user.
@immutable
class TrendChartData {
  const TrendChartData._({
    required this.start,
    required this.end,
    required this.trend,
    required this.readings,
    required this.plan,
    required this.min,
    required this.max,
  });

  /// The [days] up to [end], or all of them for null; [unitInKg] converts the
  /// weights and [minSpan] is the least the weights cover.
  factory TrendChartData.of({
    required DateTime end,
    required int? days,
    required double unitInKg,
    required double minSpan,
  }) {
    final MeasurementInterpolation ip = MeasurementInterpolation();
    final DateTime last = DateUtils.dateOnly(end);
    final DateTime first = DateUtils.dateOnly(ip.db.firstDate);
    final DateTime window = days == null
        ? first
        : DateTime(last.year, last.month, last.day - days);
    final DateTime start = window.isBefore(first) ? first : window;
    final List<double> trend = <double>[
      for (final double weight in ip.weightsInRange(from: start, to: last))
        weight / unitInKg,
    ];
    final List<ChartPoint> readings = _readings(ip, start, last, unitInKg);
    final List<ChartPoint> plan = _plan(start, last, unitInKg);
    final Iterable<double> weights = <double>[
      ...trend,
      for (final ChartPoint point in readings) point.weight,
      for (final ChartPoint point in plan) point.weight,
    ];
    final double lowest = weights.reduce(math.min);
    final double highest = weights.reduce(math.max);
    final double span = math.max(
      minSpan,
      (highest - lowest) * (1 + 2 * _headroom),
    );
    final double middle = (lowest + highest) / 2;
    return TrendChartData._(
      start: start,
      end: last,
      trend: trend,
      readings: readings,
      plan: plan,
      min: math.max(0, middle - span / 2),
      max: middle + span / 2,
    );
  }

  /// Room above and below the weights, as a fraction of what they cover.
  static const double _headroom = 0.1;

  static List<ChartPoint> _readings(
    MeasurementInterpolation ip,
    DateTime start,
    DateTime end,
    double unitInKg,
  ) {
    final List<double> weights = ip
        .measurementsInRange(from: start, to: end)
        .toList();
    final List<double> measured = ip
        .isMeasurementInRange(from: start, to: end)
        .toList();
    return <ChartPoint>[
      for (int day = 0; day < weights.length; day++)
        if (measured[day] == 1)
          (day: day.toDouble(), weight: weights[day] / unitInKg),
    ];
  }

  /// The corners of the plan: where it enters the chart, its target date and
  /// the end.
  static List<ChartPoint> _plan(DateTime start, DateTime end, double unitInKg) {
    final ({DateTime from, DateTime to})? dates = MeasurementStats().planDates;
    if (dates == null) {
      return const <ChartPoint>[];
    }
    final Set<int> days = <int>{
      math.max(0, daysBetween(start, dates.from)),
      daysBetween(start, dates.to),
      daysBetween(start, end),
    };
    return <ChartPoint>[
      for (final int day in days.toList()..sort())
        if (day >= 0 && day <= daysBetween(start, end))
          if (MeasurementStats().plannedWeightOn(
                DateTime(start.year, start.month, start.day + day),
              )
              case final double weight)
            (day: day.toDouble(), weight: weight / unitInKg),
    ];
  }

  /// First day.
  final DateTime start;

  /// Last day.
  final DateTime end;

  /// The trend on every day from [start] on.
  final List<double> trend;

  /// The readings, those of a day averaged.
  final List<ChartPoint> readings;

  /// The corners of the planned line, empty without a plan.
  final List<ChartPoint> plan;

  /// Weight at the bottom.
  final double min;

  /// Weight at the top.
  final double max;

  /// Days from [start] to [end], at least one.
  int get length => math.max(1, daysBetween(start, end));
}
