import 'package:material_ui/material_ui.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';

/// A line of the diary.
@immutable
sealed class DiaryItem {
  const DiaryItem();
}

/// The heading of a month.
class DiaryMonth extends DiaryItem {
  /// Creates the heading of the month [date] is in.
  const DiaryMonth(this.date);

  /// A day of the month.
  final DateTime date;
}

/// An entry.
class DiaryEntry extends DiaryItem {
  /// Creates the line of [entry].
  const DiaryEntry(
    this.entry, {
    required this.isFirstOfDay,
    required this.sharesDay,
  });

  /// The entry.
  final SortedMeasurement entry;

  /// Whether no line above is of the same day.
  final bool isFirstOfDay;

  /// Whether the day has other entries too.
  final bool sharesDay;

  /// When the entry is from.
  DateTime get date => entry.measurement.date;
}

/// Days without an entry between two others.
class DiaryGap extends DiaryItem {
  /// Creates the line of a gap.
  const DiaryGap({required this.from, required this.to});

  /// First day without an entry.
  final DateTime from;

  /// Last day without an entry.
  final DateTime to;
}

/// Days without an entry from which the diary mentions them.
const int _shortestGap = 2;

/// The lines of the diary for [entries], both newest first.
List<DiaryItem> diaryItems(List<SortedMeasurement> entries) {
  final List<DiaryItem> items = <DiaryItem>[];
  DateTime? above;
  for (int i = 0; i < entries.length; i++) {
    final DateTime date = entries[i].measurement.date;
    if (above != null && daysBetween(date, above) > _shortestGap) {
      items.add(
        DiaryGap(
          from: DateTime(date.year, date.month, date.day + 1),
          to: DateTime(above.year, above.month, above.day - 1),
        ),
      );
    }
    if (above == null || !DateUtils.isSameMonth(above, date)) {
      items.add(DiaryMonth(date));
    }
    final bool isFirstOfDay = !date.sameDay(above);
    items.add(
      DiaryEntry(
        entries[i],
        isFirstOfDay: isFirstOfDay,
        sharesDay:
            !isFirstOfDay ||
            (i + 1 < entries.length &&
                date.sameDay(entries[i + 1].measurement.date)),
      ),
    );
    above = date;
  }
  return items;
}

/// The line of [items] to show for [day]: its entry or else the next older
/// one, with the heading if it is the first of its month.
int diaryIndexOf(List<DiaryItem> items, DateTime day) {
  final int found = items.indexWhere(
    (DiaryItem item) => item is DiaryEntry && daysBetween(item.date, day) >= 0,
  );
  final int index = found < 0
      ? items.lastIndexWhere((DiaryItem item) => item is DiaryEntry)
      : found;
  return index > 0 && items[index - 1] is DiaryMonth ? index - 1 : index;
}

/// Where [query] is in [note], whatever the case of its letters.
Iterable<Match> noteMatches(String note, String query) => RegExp(
  RegExp.escape(query),
  caseSensitive: false,
  unicode: true,
).allMatches(note);

/// The entries whose note has [query] in it, all with a note if it is empty.
List<DiaryEntry> searchDiary(List<SortedMeasurement> entries, String query) =>
    <DiaryEntry>[
      for (final SortedMeasurement entry in entries)
        if (entry.measurement.note case final String note
            when query.isEmpty || noteMatches(note, query).isNotEmpty)
          DiaryEntry(entry, isFirstOfDay: true, sharesDay: false),
    ];

/// The last seven days in kg: how far the trend moved, null without one, and
/// the lowest and highest reading.
typedef DiaryWeek = ({double? change, double low, double high});

/// The week up to [today], null without an entry in it.
DiaryWeek? diaryWeek(
  List<SortedMeasurement> entries,
  MeasurementInterpolation trend, {
  required DateTime today,
  required bool hasTrend,
}) {
  final List<double> weights = <double>[
    for (final SortedMeasurement entry in entries.takeWhile(
      (SortedMeasurement entry) =>
          daysBetween(entry.measurement.date, today) < DateTime.daysPerWeek,
    ))
      entry.measurement.weight,
  ]..sort();
  if (weights.isEmpty) {
    return null;
  }
  final double? now = trend.interpolationForDay(today);
  final DateTime weekAgo = DateTime(
    today.year,
    today.month,
    today.day - DateTime.daysPerWeek,
  );
  // Before the first entry the curve only leads in.
  final bool covered =
      hasTrend && !weekAgo.isBefore(DateUtils.dateOnly(trend.db.firstDate));
  final double? before = covered ? trend.interpolationForDay(weekAgo) : null;
  return (
    change: now == null || before == null ? null : now - before,
    low: weights.first,
    high: weights.last,
  );
}
