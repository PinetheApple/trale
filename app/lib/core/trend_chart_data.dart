import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:ml_linalg/vector.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/goal_plan.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/measurement_stats.dart';

/// A point of the chart: days after its start, and a weight.
typedef ChartPoint = ({double day, double weight});

/// The weights a reading is expected between on a day.
typedef ChartBand = ({double low, double high});

/// What a chart of the trend draws, in the unit of the user.
@immutable
class TrendChartData {
  const TrendChartData._({
    required this.start,
    required this.end,
    required this.trend,
    required this.readings,
    required this.band,
    required this.plan,
    required this.min,
    required this.max,
  });

  /// The days of [curve] from [from], or its first one for null, to [end].
  ///
  /// [unitInKg] converts the weights and [minSpan] is the least they cover.
  factory TrendChartData.of(
    MeasurementInterpolationBaseclass curve, {
    required DateTime? from,
    required DateTime end,
    required double unitInKg,
    required double minSpan,
    bool showReadings = true,
    bool showBand = false,
    bool showPlan = true,
  }) {
    final DateTime last = DateUtils.dateOnly(end);
    final DateTime first = DateUtils.dateOnly(curve.db.firstDate);
    final DateTime start = from == null || from.isBefore(first)
        ? first
        : DateUtils.dateOnly(from);
    List<double> inUnit(Vector weights) => <double>[
      for (final double weight in weights) weight / unitInKg,
    ];
    final List<double> trend = inUnit(
      curve.weightsInRange(from: start, to: last),
    );
    final List<ChartPoint> readings = showReadings
        ? _readings(curve, start, last, unitInKg)
        : const <ChartPoint>[];
    final List<ChartBand> band = showBand && curve.hasBand
        ? _band(curve, start, trend.length, unitInKg)
        : const <ChartBand>[];
    final List<ChartPoint> plan = showPlan
        ? _plan(start, last, unitInKg)
        : const <ChartPoint>[];
    final ({double min, double max}) limits = _limits(<double>[
      ...trend,
      for (final ChartPoint point in readings) point.weight,
      for (final ChartPoint point in plan) point.weight,
      for (final ChartBand day in band) ...<double>[day.low, day.high],
    ], minSpan);
    return TrendChartData._(
      start: start,
      end: last,
      trend: trend,
      readings: readings,
      band: band,
      plan: plan,
      min: limits.min,
      max: limits.max,
    );
  }

  /// The [readings] alone from [start] to [end], in their unit.
  ///
  /// [minSpan] is the least they cover.
  factory TrendChartData.ofReadings(
    List<ChartPoint> readings, {
    required DateTime start,
    required DateTime end,
    required double minSpan,
  }) {
    final ({double min, double max}) limits = _limits(<double>[
      for (final ChartPoint point in readings) point.weight,
    ], minSpan);
    return TrendChartData._(
      start: start,
      end: end,
      trend: const <double>[],
      readings: readings,
      band: const <ChartBand>[],
      plan: const <ChartPoint>[],
      min: limits.min,
      max: limits.max,
    );
  }

  /// Room above and below the weights, as a fraction of what they cover.
  static const double _headroom = 0.1;

  static ({double min, double max}) _limits(
    List<double> weights,
    double minSpan,
  ) {
    final double lowest = weights.reduce(math.min);
    final double highest = weights.reduce(math.max);
    final double span = math.max(
      minSpan,
      (highest - lowest) * (1 + 2 * _headroom),
    );
    final double middle = (lowest + highest) / 2;
    return (min: math.max(0, middle - span / 2), max: middle + span / 2);
  }

  static List<ChartPoint> _readings(
    MeasurementInterpolationBaseclass curve,
    DateTime start,
    DateTime end,
    double unitInKg,
  ) {
    final List<double> weights = curve
        .measurementsInRange(from: start, to: end)
        .toList();
    final List<double> measured = curve
        .isMeasurementInRange(from: start, to: end)
        .toList();
    return <ChartPoint>[
      for (int day = 0; day < weights.length; day++)
        if (measured[day] == 1)
          (day: day.toDouble(), weight: weights[day] / unitInKg),
    ];
  }

  static List<ChartBand> _band(
    MeasurementInterpolationBaseclass curve,
    DateTime start,
    int days,
    double unitInKg,
  ) {
    final int first = curve.indexForDay(start)!;
    return <ChartBand>[
      for (int day = first; day < first + days; day++)
        (
          low: curve.bandLower[day] / unitInKg,
          high: curve.bandUpper[day] / unitInKg,
        ),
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
          if (MeasurementStats().plannedWeightOn(dayAfter(start, day))
              case final double weight)
            (day: day.toDouble(), weight: weight / unitInKg),
    ];
  }

  /// First day.
  final DateTime start;

  /// Last day.
  final DateTime end;

  /// The trend on every day from [start] on, empty for readings alone.
  final List<double> trend;

  /// The readings, those of a day averaged.
  final List<ChartPoint> readings;

  /// Where a reading is expected on every day, empty if it is not shown.
  final List<ChartBand> band;

  /// The corners of the planned line, empty without a plan.
  final List<ChartPoint> plan;

  /// Weight at the bottom.
  final double min;

  /// Weight at the top.
  final double max;

  /// Days from [start] to [end], at least one.
  int get length => math.max(1, daysBetween(start, end));
}
