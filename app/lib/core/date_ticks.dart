import 'package:trale/core/date_words.dart';

/// What a label of a time axis names.
enum DateTickKind {
  /// The day of the month.
  day,

  /// The month.
  month,

  /// The year.
  year,
}

/// A label of a time axis.
typedef DateTick = ({DateTime day, DateTickKind kind});

const List<int> _daySteps = <int>[1, 2, 5, 10, 15];
const List<int> _monthSteps = <int>[1, 2, 3, 6];
const List<int> _yearSteps = <int>[1, 2, 5, 10, 20];

/// Mean lengths of a month and a year, in days.
const double _daysPerMonth = 30.44;
const double _daysPerYear = 365.25;

/// The labels from [start] to [end], as close as [maxTicks] allows.
List<DateTick> dateTicks(
  DateTime start,
  DateTime end, {
  required int maxTicks,
}) {
  final int days = daysBetween(start, end);
  bool fits(double step) => days / step <= maxTicks;
  List<DateTick> within(Iterable<DateTick> ticks) => ticks
      .where(
        (DateTick tick) =>
            daysBetween(start, tick.day) >= 0 &&
            daysBetween(tick.day, end) >= 0,
      )
      .toList();
  for (final int step in _daySteps) {
    if (fits(step.toDouble())) {
      return within(_dayTicks(start, end, step));
    }
  }
  for (final int step in _monthSteps) {
    if (fits(step * _daysPerMonth)) {
      return within(_monthTicks(start, end, step));
    }
  }
  final int step = _yearSteps.firstWhere(
    (int step) => fits(step * _daysPerYear),
    orElse: () => _yearSteps.last,
  );
  return within(<DateTick>[
    for (int year = start.year; year <= end.year; year++)
      if (year % step == 0) (day: DateTime(year), kind: DateTickKind.year),
  ]);
}

/// The first of each month, and every [step] days after it while the next
/// first is not too close.
Iterable<DateTick> _dayTicks(DateTime start, DateTime end, int step) sync* {
  for (
    DateTime month = DateTime(start.year, start.month);
    !month.isAfter(end);
    month = DateTime(month.year, month.month + 1)
  ) {
    yield (day: month, kind: DateTickKind.month);
    final int length = DateTime(month.year, month.month + 1, 0).day;
    for (int day = 1 + step; length + 1 - day > step / 2; day += step) {
      yield (
        day: DateTime(month.year, month.month, day),
        kind: DateTickKind.day,
      );
    }
  }
}

/// Every [step]th month of the year, with the year instead of January.
Iterable<DateTick> _monthTicks(DateTime start, DateTime end, int step) sync* {
  for (
    DateTime month = DateTime(start.year);
    !month.isAfter(end);
    month = DateTime(month.year, month.month + step)
  ) {
    yield (
      day: month,
      kind: month.month == DateTime.january
          ? DateTickKind.year
          : DateTickKind.month,
    );
  }
}
