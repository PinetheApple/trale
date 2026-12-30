import 'package:trale/core/constants.dart';

/// What a row below the chart of Today shows.
enum TodayRow {
  /// The last scale reading and when it was.
  lastReading,

  /// Change of the trend per week.
  pace,

  /// What is left to the next milestone.
  milestone,

  /// What is left to the goal.
  goal,

  /// Difference of the trend from the plan.
  plan,

  /// When the trend reaches the goal at its pace.
  goalDate,

  /// Change of the trend over the last 30 days.
  monthChange,

  /// Estimated energy balance per day.
  energyBalance,

  /// Body mass index.
  bmi,

  /// The last waist measurement.
  waist,

  /// Highest and lowest weight.
  extremes,
}

/// Stored form of [rows]: their names in order, comma-separated.
String encodeTodayRows(List<TodayRow> rows) =>
    rows.map((TodayRow row) => row.name).join(',');

/// The rows stored as [value] by [encodeTodayRows].
List<TodayRow> decodeTodayRows(String value) => <TodayRow>[
  if (value.isNotEmpty)
    for (final String name in value.split(',')) TodayRow.values.byName(name),
];

/// Whether [value] is a form [encodeTodayRows] writes.
bool isTodayRows(String value) {
  final List<String> names = value.isEmpty ? <String>[] : value.split(',');
  return names.length <= maxTodayRows &&
      names.toSet().length == names.length &&
      names.every(TodayRow.values.asNameMap().containsKey);
}
