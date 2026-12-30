import 'package:material_ui/material_ui.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/theme/app_layout.dart';

/// The day in front of a line of the diary.
class DiaryDayLabel extends StatelessWidget {
  /// Creates the label of [date], which takes its room without one too.
  const DiaryDayLabel({
    required this.date,
    required this.words,
    this.showsMonth = false,
    this.color,
    super.key,
  });

  /// The day, null where a line above has it.
  final DateTime? date;

  /// Writes the dates.
  final DateWords words;

  /// Whether the month is below the day instead of the weekday.
  final bool showsMonth;

  /// Colour of the text, by default that of text.
  final Color? color;

  /// Line height of the number of the day, close to the word below.
  static const double _dayHeight = 1.25;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: MediaQuery.textScalerOf(context).scale(AppLayout.diaryDayWidth),
    child: switch (date) {
      final DateTime date => _day(context, date),
      null => null,
    },
  );

  Widget _day(BuildContext context, DateTime date) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      label: words.weekday(date),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '${date.day}',
            style: theme.textTheme.titleLarge!.copyWith(
              height: _dayHeight,
              color: color,
            ),
          ),
          Text(
            showsMonth ? words.shortMonth(date) : words.shortWeekday(date),
            style: theme.textTheme.bodySmall!.copyWith(
              color: color ?? theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
