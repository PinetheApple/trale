import 'package:material_ui/material_ui.dart';
import 'package:trale/core/bidi.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/iso_day.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/milestone.dart';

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

/// Something of a day.
sealed class DiaryDay extends DiaryItem {
  const DiaryDay();

  /// When it is from.
  DateTime get date;
}

/// An entry.
class DiaryEntry extends DiaryDay {
  /// Creates the line of [entry].
  const DiaryEntry(
    this.entry, {
    required this.isFirstOfDay,
    required this.sharesDay,
    this.body = const <BodyMeasurement>[],
  });

  /// The entry.
  final SortedMeasurement entry;

  /// Whether no entry above is of the same day.
  final bool isFirstOfDay;

  /// Whether the day has other entries too.
  final bool sharesDay;

  /// What was measured on the day, if the line shows it.
  final List<BodyMeasurement> body;

  @override
  DateTime get date => entry.measurement.date;
}

/// What was measured on a day without an entry.
class DiaryBody extends DiaryDay {
  /// Creates the line of [records], at least one and all of one day.
  const DiaryBody(this.records);

  /// The measurements.
  final List<BodyMeasurement> records;

  @override
  DateTime get date => records.first.day;
}

/// A milestone that was reached.
class DiaryMilestone extends DiaryDay {
  /// Creates the line of [milestone].
  const DiaryMilestone(this.milestone, {required this.showsDay});

  /// The milestone.
  final Milestone milestone;

  /// Whether no line below names its day.
  final bool showsDay;

  @override
  DateTime get date => milestone.day;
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

/// [records] by their day.
Map<DateTime, List<T>> _byDay<T>(
  Iterable<T> records,
  DateTime Function(T record) dayOf,
) {
  final Map<DateTime, List<T>> days = <DateTime, List<T>>{};
  for (final T record in records) {
    days.putIfAbsent(dayOf(record), () => <T>[]).add(record);
  }
  return days;
}

/// Days without an entry from which the diary mentions them.
const int _shortestGap = 2;

/// The lines of the diary for [entries], [body] and [milestones], all newest
/// first.
List<DiaryItem> diaryItems(
  List<SortedMeasurement> entries, {
  List<BodyMeasurement> body = const <BodyMeasurement>[],
  List<Milestone> milestones = const <Milestone>[],
}) {
  final Map<DateTime, List<SortedMeasurement>> entriesOf = _byDay(
    entries,
    (SortedMeasurement entry) => storedDay(entry.measurement.date),
  );
  final Map<DateTime, List<BodyMeasurement>> bodyOf = _byDay(
    body,
    (BodyMeasurement record) => record.day,
  );
  final Map<DateTime, List<Milestone>> milestonesOf = _byDay(
    milestones,
    (Milestone milestone) => milestone.day,
  );
  final List<DateTime> days = <DateTime>{
    ...entriesOf.keys,
    ...bodyOf.keys,
    ...milestonesOf.keys,
  }.toList()..sort((DateTime a, DateTime b) => b.compareTo(a));
  return <DiaryItem>[
    for (final (int index, DateTime day) in days.indexed) ...<DiaryItem>[
      if (index > 0) ?_gapBetween(day, days[index - 1]),
      if (index == 0 || !DateUtils.isSameMonth(days[index - 1], day))
        DiaryMonth(day),
      ..._linesOf(
        entriesOf[day] ?? const <SortedMeasurement>[],
        bodyOf[day] ?? const <BodyMeasurement>[],
        milestonesOf[day] ?? const <Milestone>[],
      ),
    ],
  ];
}

DiaryGap? _gapBetween(DateTime day, DateTime above) =>
    daysBetween(day, above) > _shortestGap
    ? DiaryGap(from: dayAfter(day, 1), to: dayAfter(above, -1))
    : null;

/// The lines of one day.
Iterable<DiaryItem> _linesOf(
  List<SortedMeasurement> entries,
  List<BodyMeasurement> body,
  List<Milestone> milestones,
) => <DiaryItem>[
  for (final Milestone milestone in milestones)
    DiaryMilestone(milestone, showsDay: entries.isEmpty && body.isEmpty),
  if (entries.isEmpty && body.isNotEmpty) DiaryBody(body),
  for (final (int index, SortedMeasurement entry) in entries.indexed)
    DiaryEntry(
      entry,
      isFirstOfDay: index == 0,
      sharesDay: entries.length > 1,
      body: index == 0 ? body : const <BodyMeasurement>[],
    ),
];

/// The line of [items] to show for [day]: the first one of it or else of the
/// next older day, with the heading if it is the first of its month.
int diaryIndexOf(List<DiaryItem> items, DateTime day) {
  final int found = items.indexWhere(
    (DiaryItem item) => item is DiaryDay && daysBetween(item.date, day) >= 0,
  );
  final int index = found < 0
      ? items.lastIndexWhere((DiaryItem item) => item is DiaryDay)
      : found;
  return index > 0 && items[index - 1] is DiaryMonth ? index - 1 : index;
}

/// What the search in the diary looks through.
enum DiaryFilter {
  /// Entries with a note.
  notes,

  /// Measurements of the body.
  measurements,

  /// Milestones.
  milestones,
}

/// Where [query] is in [text], whatever the case of its letters.
Iterable<Match> matchesOf(String text, String query) => RegExp(
  RegExp.escape(query),
  caseSensitive: false,
  unicode: true,
).allMatches(text);

/// The entries whose note has [query] in it, all with a note if it is empty.
List<DiaryEntry> searchNotes(List<SortedMeasurement> entries, String query) =>
    <DiaryEntry>[
      for (final SortedMeasurement entry in entries)
        if (entry.measurement.note case final String note
            when matchesOf(note, query).isNotEmpty)
          DiaryEntry(entry, isFirstOfDay: true, sharesDay: false),
    ];

/// The days of [body] that [textOf] writes with [query] in it.
List<DiaryBody> searchBody(
  List<BodyMeasurement> body,
  String query, {
  required String Function(List<BodyMeasurement> records) textOf,
}) => <DiaryBody>[
  for (final List<BodyMeasurement> records in _byDay(
    body,
    (BodyMeasurement record) => record.day,
  ).values)
    if (matchesOf(withoutIsolates(textOf(records)), query).isNotEmpty)
      DiaryBody(records),
];

/// Those of [milestones] that [textOf] writes with [query] in it.
List<DiaryMilestone> searchMilestones(
  List<Milestone> milestones,
  String query, {
  required String Function(Milestone milestone) textOf,
}) => <DiaryMilestone>[
  for (final Milestone milestone in milestones)
    if (matchesOf(withoutIsolates(textOf(milestone)), query).isNotEmpty)
      DiaryMilestone(milestone, showsDay: true),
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
