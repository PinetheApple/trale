import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';

/// Days a month has for a change, and how far the entry it is counted from
/// may be off.
const ({int days, int tolerance}) _month = (days: 30, tolerance: 15);

/// Days and entries a small chart covers at most.
const ({int days, int entries}) _recent = (days: 182, entries: 12);

/// How a value changed, since an entry and not a month if [since] is set.
typedef BodyChange = ({double change, DateTime? since});

/// How the newest of [entries], which are newest first, compares with a month
/// before it, or with the entry before if none is about a month older; null
/// for a single entry.
BodyChange? recentChange(List<BodyMeasurement> entries) {
  if (entries.length < 2) {
    return null;
  }
  final BodyMeasurement last = entries.first;
  int offBy(BodyMeasurement entry) =>
      (daysBetween(entry.day, last.day) - _month.days).abs();
  final BodyMeasurement closest = entries
      .skip(1)
      .reduce(
        (BodyMeasurement a, BodyMeasurement b) => offBy(b) < offBy(a) ? b : a,
      );
  return offBy(closest) <= _month.tolerance
      ? (change: last.value - closest.value, since: null)
      : (change: last.value - entries[1].value, since: entries[1].day);
}

/// Those of [entries], which are newest first, that a small chart shows.
List<BodyMeasurement> recentEntries(List<BodyMeasurement> entries) => entries
    .take(_recent.entries)
    .takeWhile(
      (BodyMeasurement entry) =>
          daysBetween(entry.day, entries.first.day) <= _recent.days,
    )
    .toList();
