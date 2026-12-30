import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/weight_texts.dart';

/// Days with readings each weekday needs.
const int _daysNeeded = 2;

/// Least a weekday differs from the trend to be named, in kg.
const double _standsOut = 0.15;

/// How the readings of each weekday differ from the trend.
class WeekdayGroup extends StatelessWidget {
  /// Creates the group from [deviations], Monday first.
  const WeekdayGroup({required this.deviations, super.key});

  /// The means of the weekdays, Monday first.
  final List<WeekdayDeviation> deviations;

  bool get _hasAll =>
      deviations.every((WeekdayDeviation day) => day.days >= _daysNeeded);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      GroupTitle(context.l10n.weekdayGroup),
      GroupNote(_hasAll ? _finding(context) : _missing(context)),
      if (_hasAll) _bars(context),
    ],
  );

  String _finding(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<double> means = <double>[
      for (final WeekdayDeviation day in deviations) day.mean,
    ];
    final double highest = means.reduce(max);
    final double lowest = means.reduce(min);
    String name(double mean) => DateWords.of(
      context,
    ).weekdayName(means.indexOf(mean) + DateTime.monday);
    if (max(highest, -lowest) < _standsOut) {
      return l10n.weekdayEven;
    }
    return highest >= -lowest
        ? l10n.weekdayHigh(weekday: name(highest))
        : l10n.weekdayLow(weekday: name(lowest));
  }

  String _missing(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final DateWords words = DateWords.of(context);
    List<String> needing(int count) => <String>[
      for (final int day in _weekdays(context))
        if (_daysNeeded - deviations[day - DateTime.monday].days == count)
          words.weekdayName(day),
    ];
    String list(List<String> names) => names.length == 1
        ? names.single
        : l10n.listEnd(
            items: names.take(names.length - 1).join(', '),
            last: names.last,
          );
    final List<String> one = needing(1);
    final List<String> two = needing(_daysNeeded);
    return <String>[
      l10n.weekdayTooFew,
      if (one.isNotEmpty)
        l10n.weekdayNeedsOne(days: list(one), count: one.length),
      if (two.isNotEmpty && two.length < DateTime.daysPerWeek)
        l10n.weekdayNeedsTwo(days: list(two), count: two.length),
    ].join(' ');
  }

  /// The weekdays in the order of the calendar.
  List<int> _weekdays(BuildContext context) {
    final int first = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    return <int>[
      for (int i = 0; i < DateTime.daysPerWeek; i++)
        (first + i - 1) % DateTime.daysPerWeek + DateTime.monday,
    ];
  }

  Widget _bars(BuildContext context) {
    final double largest = deviations
        .map((WeekdayDeviation day) => day.mean.abs())
        .reduce(max);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.spaceLg,
        vertical: AppLayout.spaceSm,
      ),
      child: Row(
        children: <Widget>[
          for (final int day in _weekdays(context))
            Expanded(
              child: _WeekdayBar(
                weekday: day,
                deviation: deviations[day - DateTime.monday].mean,
                largest: largest,
              ),
            ),
        ],
      ),
    );
  }
}

/// The bar of a weekday above or below the line, with its number and name.
class _WeekdayBar extends StatelessWidget {
  const _WeekdayBar({
    required this.weekday,
    required this.deviation,
    required this.largest,
  });

  final int weekday;
  final double deviation;
  final double largest;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DateWords words = DateWords.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Semantics(
      label: words.weekdayName(weekday),
      value: notifier.changeText(deviation, showSmall: true),
      excludeSemantics: true,
      child: Column(
        children: <Widget>[
          _half(context, isShown: deviation >= 0, isUp: true),
          ColoredBox(
            color: colors.outline,
            child: const SizedBox(
              width: double.infinity,
              height: AppLayout.hairline,
            ),
          ),
          _half(context, isShown: deviation < 0, isUp: false),
          _text(context, words.shortWeekdayName(weekday)),
        ],
      ),
    );
  }

  Widget _half(
    BuildContext context, {
    required bool isShown,
    required bool isUp,
  }) {
    final TextStyle style = Theme.of(context).textTheme.bodySmall!;
    final double label = MediaQuery.textScalerOf(
      context,
    ).scale(style.fontSize! * style.height!);
    return SizedBox(
      height: ChartLayout.weekdayBarHeight + label + AppLayout.spaceXs,
      child: isShown
          ? Column(
              verticalDirection: isUp
                  ? VerticalDirection.up
                  : VerticalDirection.down,
              spacing: AppLayout.spaceXs / 2,
              children: <Widget>[
                _bar(context),
                _text(
                  context,
                  Provider.of<TraleNotifier>(
                    context,
                  ).changeText(deviation, showUnit: false, showSmall: true),
                ),
              ],
            )
          : null,
    );
  }

  Widget _bar(BuildContext context) => FractionallySizedBox(
    widthFactor: ChartLayout.weekdayBarWidth,
    child: ColoredBox(
      color: Theme.of(context).colorScheme.primary,
      child: SizedBox(
        height: largest == 0
            ? 0
            : ChartLayout.weekdayBarHeight * deviation.abs() / largest,
      ),
    ),
  );

  // Shrinks where seven of them do not fit at a large text size.
  Widget _text(BuildContext context, String text) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall!.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}
