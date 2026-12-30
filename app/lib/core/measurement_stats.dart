import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:ml_linalg/linalg.dart';
import 'package:ml_linalg/vector.dart';

import 'package:trale/core/constants.dart' as constants;
import 'package:trale/core/date_words.dart';
import 'package:trale/core/forecast.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/vector_stats.dart';
import 'package:trale/core/weight_goal.dart';

/// How far the readings of a weekday are from the trend on average [kg], zero
/// without any, and on how many [days] there were readings.
typedef WeekdayDeviation = ({double mean, int days});

/// class providing an API to handle interpolation of measurements
class MeasurementStats {
  /// singleton constructor
  factory MeasurementStats() => _instance;

  /// single instance creation
  MeasurementStats._internal() : _testDb = null, _testIp = null;

  /// Constructor for testing with injected dependencies.
  @visibleForTesting
  MeasurementStats.forTesting({
    MeasurementDatabaseBaseclass? db,
    MeasurementInterpolation? ip,
  }) : _testDb = db,
       _testIp = ip;

  final MeasurementDatabaseBaseclass? _testDb;
  final MeasurementInterpolation? _testIp;

  /// singleton instance
  static MeasurementStats _instance = MeasurementStats._internal();

  /// Replace the singleton instance for testing.
  @visibleForTesting
  static set testInstance(MeasurementStats instance) => _instance = instance;

  /// Reset the singleton instance after testing.
  @visibleForTesting
  static void resetInstance() {
    _instance = MeasurementStats._internal();
  }

  /// get measurementbase
  MeasurementDatabaseBaseclass get db => _testDb ?? MeasurementDatabase();

  /// get interpolation
  MeasurementInterpolation get ip => _testIp ?? MeasurementInterpolation();

  /// get stats range setting
  StatsRange get _statsRange => Preferences().statsRange;

  /// get dates for stats range
  ({DateTime? from, DateTime? to}) get _dates => _statsRange.dates;

  /// cached measurements in stats range
  Vector? _measurements;

  /// get measurements in stats range
  Vector get measurements =>
      _measurements ??= ip.measured(from: fromDate, to: toDate).measurements;

  /// cached diff in stats range
  Vector? _diff;

  /// get measurements in stats range
  Vector get diff =>
      _diff ??= ip.measuredDiff(from: fromDate, to: toDate).difference;

  /// cached weights in stats range
  Vector? _weights;

  /// get weights in stats range
  Vector get weights =>
      _weights ??= ip.weightsInRange(from: fromDate, to: _trendEnd);

  /// End of the trend in the stats range: after a long break the curve only
  /// leads out behind the last measurement.
  DateTime get _trendEnd =>
      weightToday == null && toDate.isAfter(db.lastDate) ? db.lastDate : toDate;

  /// End of the stats range: now, or an earlier day the user chose.
  DateTime get toDate {
    final DateTime? to = _dates.to;
    // The first entry may be newer than a stored day.
    return to == null || to.isBefore(db.firstDate) ? DateTime.now() : to;
  }

  /// Start of the stats range, at the earliest the first measurement: before
  /// it the interpolation only leads in.
  DateTime get fromDate {
    final DateTime first = db.firstDate;
    final DateTime? from = _dates.from;
    return from == null || from.isBefore(first) || from.isAfter(toDate)
        ? first
        : from;
  }

  /// get number of measurements in stats range
  int get nMeasurements => measurements.length;

  /// Content-based hash combining date range and interpolation state.
  @override
  int get hashCode => Object.hash(toDate, fromDate, ip.hashCode);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeasurementStats && hashCode == other.hashCode;

  /// re initialize database
  void reinit() {
    _globalStreakList = null;
    _measurements = null;
    _weights = null;
    _diff = null;

    init();
  }

  /// initialize database
  void init() {}

  /// Change of the trend over the last [days] in kg, null while the diary does
  /// not cover them.
  double? changeOverDays(int days) {
    final DateTime today = DateTime.now();
    final DateTime start = dayAfter(today, -days);
    final double? weight = ip.interpolationForDay(today);
    if (db.isEmpty ||
        weight == null ||
        start.isBefore(DateUtils.dateOnly(db.firstDate))) {
      return null;
    }
    return weight - ip.interpolationForDay(start)!;
  }

  /// get max measured weight with date in stats range
  ({double? weight, DateTime? date}) get maxWeightDate {
    if (nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final ({Vector times, Vector measurements}) data = ip.measured(
      from: fromDate,
      to: toDate,
    );
    final int maxIndex = data.measurements.argmax();
    return (
      weight: data.measurements[maxIndex],
      date: DateTime.fromMillisecondsSinceEpoch(data.times[maxIndex].round()),
    );
  }

  /// get min measured weight with date in stats range
  ({double? weight, DateTime? date}) get minWeightDate {
    if (nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final ({Vector times, Vector measurements}) data = ip.measured(
      from: fromDate,
      to: toDate,
    );
    final int minIndex = data.measurements.argmin();
    return (
      weight: data.measurements[minIndex],
      date: DateTime.fromMillisecondsSinceEpoch(data.times[minIndex].round()),
    );
  }

  /// get max interpolated weight with date in stats range
  ({double? weight, DateTime? date}) get maxInterpolatedWeightDate {
    if (nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final Vector dates = ip.timesInRange(from: fromDate, to: _trendEnd);
    final int maxIndex = weights.argmax();
    return (
      weight: weights[maxIndex],
      date: DateTime.fromMillisecondsSinceEpoch(dates[maxIndex].round()),
    );
  }

  /// get min interpolated weight with date in stats range
  ({double? weight, DateTime? date}) get minInterpolatedWeightDate {
    if (nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final Vector dates = ip.timesInRange(from: fromDate, to: _trendEnd);
    final int minIndex = weights.argmin();
    return (
      weight: weights[minIndex],
      date: DateTime.fromMillisecondsSinceEpoch(dates[minIndex].round()),
    );
  }

  /// Mean measurement in the stats range, null without one.
  double? get meanWeight => nMeasurements == 0 ? null : measurements.mean();

  /// Mean of the trend in the stats range.
  double get meanInterpolatedWeight => weights.mean();

  /// Median measurement in the stats range, null without one.
  double? get medianWeight => nMeasurements == 0 ? null : measurements.median();

  /// Median of the trend in the stats range.
  double get medianInterpolatedWeight => weights.median();

  /// Body mass index of the trend today at [height] cm, null without either.
  double? bmiAt(double? height) {
    final double? weight = weightToday;
    return height == null || weight == null
        ? null
        : weight / pow(height / _cmPerMetre, 2);
  }

  static const double _cmPerMetre = 100;

  /// Trend weight at the start of the stats range [kg].
  double? get weightAtStart => ip.interpolationForDay(fromDate);

  /// Change of the trend over the stats range [kg]; negative for a loss.
  double? get totalChange {
    final double? start = weightAtStart;
    final double? end = ip.interpolationForDay(toDate);
    if (start == null || end == null) {
      return null;
    }
    return end - start;
  }

  ////////////////////////////////////////////////////////////////////
  // Global stats (always computed over the full measurement range) //
  ////////////////////////////////////////////////////////////////////

  /// get total number of measurements (all time)
  int get globalNMeasurements => db.nMeasurements;

  Vector? _globalStreakList;

  /// get list of all streaks (all time)
  Vector get globalStreakList => _globalStreakList ??= _estimateStreakList();

  /// Days in a row with a measurement, up to today, or to yesterday while
  /// today's is still to come.
  Duration get globalCurrentStreak {
    final DateTime now = DateTime.now();
    final DateTime yesterday = DateTime(now.year, now.month, now.day - 1);
    return ip.hasMeasurementOnDay(now) || ip.hasMeasurementOnDay(yesterday)
        ? Duration(days: globalStreakList.last.round())
        : Duration.zero;
  }

  /// get max streak (all time)
  Duration get globalMaxStreak =>
      Duration(days: globalStreakList.max().round());

  /// Longest run of days without a measurement between two measurements
  /// (all time).
  Duration get globalLongestGap {
    int longest = 0;
    int gap = 0;
    bool measured = false;
    for (final double isMS in ip.isMeasurement) {
      if (isMS.round() == 1) {
        longest = max(longest, gap);
        measured = true;
        gap = 0;
      } else if (measured) {
        gap++;
      }
    }
    return Duration(days: longest);
  }

  /// get frequency of taking measurements (all time) [/week]
  double? get globalFrequency {
    final Duration span = DateUtils.dateOnly(
      DateTime.now(),
    ).difference(DateUtils.dateOnly(db.firstDate));
    // Rounded, as a day is an hour shorter or longer when the clocks change.
    final int days = (span.inHours / Duration.hoursPerDay).round() + 1;
    return DateTime.daysPerWeek * globalNMeasurements / days;
  }

  /// get global max weight with date
  ({double? weight, DateTime? date}) get globalMaxWeightDate {
    if (db.nMeasurements == 0) {
      return (weight: null, date: null);
    }
    Measurement currentMax = db.measurements.first;
    for (final Measurement m in db.measurements) {
      if (m.weight > currentMax.weight) {
        currentMax = m;
      }
    }
    return (weight: currentMax.weight, date: currentMax.date);
  }

  /// get global min weight with date
  ({double? weight, DateTime? date}) get globalMinWeightDate {
    if (db.nMeasurements == 0) {
      return (weight: null, date: null);
    }
    Measurement currentMin = db.measurements.first;
    for (final Measurement m in db.measurements) {
      if (m.weight <= currentMin.weight) {
        currentMin = m;
      }
    }
    return (weight: currentMin.weight, date: currentMin.date);
  }

  /// get global interpolated max weight with date
  ({double? weight, DateTime? date}) get globalMaxInterpolatedWeightDate {
    if (db.nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final Vector weights = ip.weightsInRange(
      from: db.firstDate,
      to: DateTime.now(),
    );
    final Vector dates = ip.timesInRange(
      from: db.firstDate,
      to: DateTime.now(),
    );
    // get where weights is max
    final int maxIndex = weights.argmax();
    return (
      weight: weights[maxIndex],
      date: DateTime.fromMillisecondsSinceEpoch(dates[maxIndex].round()),
    );
  }

  /// get global interpolated min weight with date
  ({double? weight, DateTime? date}) get globalMinInterpolatedWeightDate {
    if (db.nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final Vector weights = ip.weightsInRange(
      from: db.firstDate,
      to: DateTime.now(),
    );
    final Vector dates = ip.timesInRange(
      from: db.firstDate,
      to: DateTime.now(),
    );
    // get where weights is min
    final int minIndex = weights.argmin();
    return (
      weight: weights[minIndex],
      date: DateTime.fromMillisecondsSinceEpoch(dates[minIndex].round()),
    );
  }

  // ---- Shared helpers ----

  /// Estimate streak list for a given date range.
  Vector _estimateStreakList() {
    int streak = 0;
    final List<int> streakList = <int>[0]; // catch for no measurements
    for (final double isMS in ip.isMeasurement) {
      if (isMS.round() == 1) {
        streak++;
      } else if (streak > 0) {
        streakList.add(streak);
        streak = 0;
      }
    }
    return Vector.fromList(streakList);
  }

  /// Change of the trend per day [kg] in each of the last full weeks, newest
  /// first and up to [constants.maxForecastWeeks].
  List<double> get recentPaces {
    final DateTime today = DateTime.now();
    final double? weight = weightToday;
    if (db.isEmpty || weight == null) {
      return const <double>[];
    }
    final int weeks = min(
      constants.maxForecastWeeks,
      daysBetween(db.firstDate, today) ~/ DateTime.daysPerWeek,
    );
    final List<double> ends = <double>[
      for (int week = 0; week <= weeks; week++)
        ip.interpolationForDay(dayAfter(today, -week * DateTime.daysPerWeek))!,
    ];
    return <double>[
      for (int week = 0; week < weeks; week++)
        (ends[week] - ends[week + 1]) / DateTime.daysPerWeek,
    ];
  }

  /// When the trend enters [range], null without a trend that reaches today.
  GoalForecast? forecastTo(TargetRange range) => switch (weightToday) {
    final double weight => forecastGoal(
      range: range,
      weight: weight,
      pace: rate,
      recentPaces: recentPaces,
    ),
    null => null,
  };

  /// get number of days up to today on which the trend stayed in [range]
  int daysInTargetRange(TargetRange range) {
    final int? idxTo = ip.indexForDay(DateTime.now());
    if (idxTo == null || db.isEmpty) {
      return 0;
    }
    final int idxFirst = ip.indexForDay(db.firstDate) ?? 0;
    int days = 0;
    while (idxTo - days >= idxFirst &&
        range.contains(ip.weights[idxTo - days])) {
      days++;
    }
    return days;
  }

  /// The rate in kg/day the cards show and the forecasts continue, see
  /// [MeasurementInterpolationBaseclass.slopeAtDay].
  double get rate => ip.slopeAtDay(DateTime.now());

  /// get daily calorie deficit based on [rate] [kcal/day]
  /// give in precision of 10 kcal/day
  int get dailyDeficit => (rate * constants.kcalPerKg / 10).round() * 10;

  /// Trend [kg/week], see [rate].
  double get weeklyTrend => rate * DateTime.daysPerWeek;

  /// [weeklyTrend] relative to [weightToday] [%/week].
  double? get weeklyTrendPercent {
    final double? weight = weightToday;
    return weight == null ? null : 100 * weeklyTrend / weight;
  }

  /// Trend [kg/month], see [rate].
  double get monthlyTrend => rate * 30;

  /// Mean difference of the measurements from the trend in the stats range
  /// on each weekday [kg], from Monday to Sunday, and the days it is from.
  List<WeekdayDeviation> get weekdayDeviation {
    final ({Vector times, Vector difference}) data = ip.measuredDiff(
      from: fromDate,
      to: toDate,
    );
    final List<double> sums = List<double>.filled(DateTime.daysPerWeek, 0);
    final List<int> counts = List<int>.filled(DateTime.daysPerWeek, 0);
    for (int i = 0; i < data.times.length; i++) {
      final int weekday = DateTime.fromMillisecondsSinceEpoch(
        data.times[i].round(),
      ).weekday;
      // The difference is the trend minus the measurement.
      sums[weekday - DateTime.monday] -= data.difference[i];
      counts[weekday - DateTime.monday]++;
    }
    return <WeekdayDeviation>[
      for (int day = 0; day < DateTime.daysPerWeek; day++)
        (mean: sums[day] / max(1, counts[day]), days: counts[day]),
    ];
  }

  /// get interpolated weight today [kg]
  double? get weightToday => ip.interpolationForDay(DateTime.now());

  /// get forecast weight in n days [kg], continued at [rate]
  double? weightInNDays(int nDays) {
    final double? today = weightToday;
    if (today == null) {
      return null;
    }
    return today + rate * nDays;
  }

  /// get forecast weight in 1 week [kg], continued at [rate]
  double? get weightInOneWeek => weightInNDays(7);

  /// get forecast weight in 1 month [kg], continued at [rate]
  double? get weightInOneMonth => weightInNDays(30);

  /// get standard deviation from interpolation in stats range
  double? get std {
    final Vector diff = this.diff;
    if (diff.isEmpty) {
      return null;
    }
    return sqrt(diff.pow(2).mean());
  }
}
