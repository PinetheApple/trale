import 'package:trale/core/date_words.dart';
import 'package:trale/core/preferences.dart';

/// Periods the statistics can cover.
enum StatsRange {
  /// All entries.
  all,

  /// Since the goal was set.
  sinceTarget,

  /// The last 365 days.
  lastYear,

  /// From one chosen day to another.
  custom,

  /// The last 30 days.
  lastMonth,

  /// The last 60 days.
  lastTwoMonths,

  /// The last 180 days.
  lastHalfYear,
}

/// Dates and names of a [StatsRange].
extension StatsRangeExtension on StatsRange {
  /// Length in days, null for the periods that start on a certain day.
  int? get days => switch (this) {
    StatsRange.lastMonth => 30,
    StatsRange.lastTwoMonths => 60,
    StatsRange.lastHalfYear => 180,
    StatsRange.lastYear => 365,
    StatsRange.all || StatsRange.sinceTarget || StatsRange.custom => null,
  };

  /// First and last day, null where the entries set them.
  ({DateTime? from, DateTime? to}) get dates {
    if (days case final int days) {
      return (from: dayAfter(DateTime.now(), -days), to: null);
    }
    final Preferences prefs = Preferences();
    return switch (this) {
      StatsRange.sinceTarget => (from: prefs.userTargetWeightSetDate, to: null),
      StatsRange.custom => (from: prefs.statsRangeFrom, to: prefs.statsRangeTo),
      _ => (from: null, to: null),
    };
  }

  /// The periods to choose from for a diary of [span] days: a year only once
  /// there are entries to fill it.
  static List<StatsRange> offered({required int span, required bool hasGoal}) =>
      <StatsRange>[
        StatsRange.lastMonth,
        StatsRange.lastTwoMonths,
        StatsRange.lastHalfYear,
        if (span >= StatsRange.lastYear.days!) StatsRange.lastYear,
        if (hasGoal) StatsRange.sinceTarget,
        StatsRange.all,
        StatsRange.custom,
      ];
}

/// Reads a stored [StatsRange].
extension StatsRangeParsing on String {
  /// The range of this name, or null if there is none.
  StatsRange? toStatsRange() => StatsRange.values.asNameMap()[this];
}
