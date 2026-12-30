import 'package:material_ui/material_ui.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/daily_sentence.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_goal.dart';

/// What Today can show.
enum TodayState {
  /// No entries at all.
  empty,

  /// Too few days with entries for a trend.
  starting,

  /// The last entry is too old to continue the trend.
  gap,

  /// The trend reaches today.
  current,
}

/// What Today shows of the diary on one day.
@immutable
class TodaySummary {
  const TodaySummary._({
    required this.state,
    required this.today,
    this.weight,
    this.trendDay,
    this.lastEntry,
    this.sentence,
  });

  /// The summary on [today], with the goal of [notifier].
  factory TodaySummary.of(TraleNotifier notifier, {required DateTime today}) {
    final List<SortedMeasurement> entries =
        MeasurementDatabase().sortedMeasurements;
    if (entries.isEmpty) {
      return TodaySummary._(state: TodayState.empty, today: today);
    }
    final SortedMeasurement last = entries.first;
    final int measuredDays = daysWithEntries(entries);
    final int sinceEntry = daysBetween(last.measurement.date, today);
    final TodayState state = measuredDays < trendFirstDays
        ? TodayState.starting
        : sinceEntry > trendMaxGapDays
        ? TodayState.gap
        : TodayState.current;
    final DateTime trendDay = state == TodayState.gap
        ? last.measurement.date
        : today;
    final double weight = state == TodayState.starting
        ? last.measurement.weight
        : MeasurementInterpolation().interpolationForDay(trendDay)!;
    return TodaySummary._(
      state: state,
      today: today,
      weight: weight,
      trendDay: trendDay,
      lastEntry: last,
      sentence: _sentence(
        notifier,
        today: today,
        trend: weight,
        measuredDays: measuredDays,
        last: last.measurement,
      ),
    );
  }

  static DailySentence _sentence(
    TraleNotifier notifier, {
    required DateTime today,
    required double trend,
    required int measuredDays,
    required Measurement last,
  }) {
    final MeasurementInterpolation ip = MeasurementInterpolation();
    final TargetRange? range = notifier.effectiveTargetRange;
    return dailySentence((
      measuredDays: measuredDays,
      daysSinceEntry: daysBetween(last.date, today),
      trend: trend,
      slope: ip.slopeAtDay(today),
      slopeWeekAgo: ip.slopeAtDay(
        DateTime(today.year, today.month, today.day - DateTime.daysPerWeek),
      ),
      readingToday: !notifier.trendOnly && last.date.sameDay(today)
          ? last.weight
          : null,
      goal: notifier.weightGoal,
      target: notifier.effectiveTargetWeight,
      daysInRange: range == null
          ? 0
          : MeasurementStats().daysInTargetRange(range),
    ));
  }

  /// What there is to show.
  final TodayState state;

  /// The day the summary is of.
  final DateTime today;

  /// The trend in kg, or the last reading while there is no trend yet; null
  /// without entries.
  final double? weight;

  /// The day the trend is of, null without entries.
  final DateTime? trendDay;

  /// The latest entry, null without entries.
  final SortedMeasurement? lastEntry;

  /// The sentence of the day, null without entries.
  final DailySentence? sentence;

  /// Whether there is an entry of today.
  bool get isLogged => today.sameDay(lastEntry?.measurement.date);
}

/// Days with an entry in [entries], newest first, up to the
/// [trendFirstDays] that matter.
int daysWithEntries(List<SortedMeasurement> entries) {
  int days = 0;
  DateTime? above;
  for (final SortedMeasurement entry in entries) {
    if (!entry.measurement.date.sameDay(above)) {
      days++;
    }
    if (days == trendFirstDays) {
      break;
    }
    above = entry.measurement.date;
  }
  return days;
}
