import 'package:trale/core/date_words.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';

/// A week of the list of Trends, weights in kg.
typedef WeekRow = ({
  /// First day of the week.
  DateTime start,

  /// The trend at the end of the week, or of the period.
  double trend,

  /// Change of the trend since the end of the week before.
  double change,

  /// Entries in the week.
  int entries,
});

/// The weeks from [from] to [to], newest first, each starting on
/// [firstWeekday] as [DateTime] counts them.
List<WeekRow> weekRows({
  required DateTime from,
  required DateTime to,
  required int firstWeekday,
}) {
  final MeasurementInterpolation ip = MeasurementInterpolation();
  final Map<DateTime, int> entries = <DateTime, int>{};
  DateTime weekOf(DateTime day) =>
      dayAfter(day, -((day.weekday - firstWeekday) % DateTime.daysPerWeek));
  for (final Measurement m in MeasurementDatabase().measurements) {
    if (daysBetween(from, m.date) >= 0 && daysBetween(m.date, to) >= 0) {
      entries.update(weekOf(m.date), (int n) => n + 1, ifAbsent: () => 1);
    }
  }
  final List<WeekRow> rows = <WeekRow>[];
  double before = ip.interpolationForDay(from)!;
  for (
    DateTime start = weekOf(from);
    daysBetween(start, to) >= 0;
    start = dayAfter(start, DateTime.daysPerWeek)
  ) {
    final DateTime last = dayAfter(start, DateTime.daysPerWeek - 1);
    final double trend = ip.interpolationForDay(last.isAfter(to) ? to : last)!;
    rows.add((
      start: start,
      trend: trend,
      change: trend - before,
      entries: entries[start] ?? 0,
    ));
    before = trend;
  }
  return rows.reversed.toList();
}
