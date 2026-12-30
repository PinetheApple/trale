import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/today_row.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/pages/settings_profile.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/weight_texts.dart';

/// Title and value of a row, and what a tap opens.
typedef _RowContent = ({String title, String? value, VoidCallback onTap});

/// The rows below the chart of Today, as chosen in the settings.
class TodayRows extends StatelessWidget {
  /// Creates the rows for [summary], which has a trend.
  const TodayRows({
    required this.summary,
    required this.onOpenDay,
    required this.onOpenTrends,
    super.key,
  });

  /// What Today shows.
  final TodaySummary summary;

  /// Opens the diary at a day.
  final ValueChanged<DateTime> onOpenDay;

  /// Opens the statistics.
  final VoidCallback onOpenTrends;

  /// Rows that say something without a trend that reaches today.
  static const Set<TodayRow> _withoutTrend = <TodayRow>{
    TodayRow.lastReading,
    TodayRow.extremes,
  };

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final _Contents contents = _Contents(
      summary: summary,
      notifier: notifier,
      l10n: context.l10n,
      words: DateWords.of(context),
      stats: MeasurementStats(),
      timeOf: (DateTime date) => TimeOfDay.fromDateTime(date).format(context),
      bmi: MeasurementStats().currentBMI(context),
      openDay: onOpenDay,
      openTrends: onOpenTrends,
      openGoal: () => openProfile(context),
    );
    return RowGroup(
      children: <Widget>[
        for (final TodayRow row in notifier.todayRows)
          if (summary.state == TodayState.current ||
              _withoutTrend.contains(row))
            _row(contents.of(row)),
      ],
    );
  }

  Widget _row(_RowContent content) => AppListRow(
    title: content.title,
    value: content.value,
    onTap: content.onTap,
    showChevron: true,
  );
}

/// Opens the settings with the goal and the height.
void openProfile(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const ProfileSettingsPage()));

/// Works out what the rows say.
class _Contents {
  const _Contents({
    required this.summary,
    required this.notifier,
    required this.l10n,
    required this.words,
    required this.stats,
    required this.timeOf,
    required this.bmi,
    required this.openDay,
    required this.openTrends,
    required this.openGoal,
  });

  final TodaySummary summary;
  final TraleNotifier notifier;
  final AppLocalizations l10n;
  final DateWords words;
  final MeasurementStats stats;
  final String Function(DateTime date) timeOf;
  final double? bmi;
  final ValueChanged<DateTime> openDay;
  final VoidCallback openTrends;
  final VoidCallback openGoal;

  _RowContent of(TodayRow row) => switch (row) {
    TodayRow.lastReading => _lastReading(),
    TodayRow.pace => _trend(
      l10n.pace,
      l10n.pacePerWeek(change: notifier.changeText(stats.weeklyTrend)),
    ),
    TodayRow.goal => _goal(),
    TodayRow.plan => _plan(),
    TodayRow.goalDate => _goalDate(),
    TodayRow.monthChange => _trend(l10n.lastThirtyDays, _monthChange()),
    TodayRow.energyBalance => _trend(
      l10n.energyBalance,
      l10n.energyPerDay(kcal: _signed(stats.dailyDeficit)),
    ),
    TodayRow.bmi => (
      title: l10n.bmi,
      value: bmi?.toStringAsFixed(1) ?? l10n.addYourHeight,
      onTap: bmi == null ? openGoal : openTrends,
    ),
    TodayRow.extremes => _extremes(),
  };

  _RowContent _trend(String title, String value) =>
      (title: title, value: value, onTap: openTrends);

  String _signed(int number) =>
      number < 0 ? '\u2212${-number}' : (number > 0 ? '+$number' : '0');

  _RowContent _lastReading() {
    final Measurement last = summary.lastEntry!.measurement;
    final String weight = notifier.weightText(last.weight);
    final int daysAgo = daysBetween(last.date, summary.today);
    return (
      title: daysAgo == 0
          ? l10n.scaleAt(time: timeOf(last.date))
          : l10n.lastReading,
      value: switch (daysAgo) {
        0 => weight,
        1 => l10n.weightYesterday(weight: weight),
        _ => l10n.weightOnDay(weight: weight, day: words.day(last.date)),
      },
      onTap: () => openDay(last.date),
    );
  }

  _RowContent _goal() {
    final double? target = notifier.effectiveTargetWeight;
    if (target == null) {
      return (title: l10n.setGoal, value: null, onTap: openGoal);
    }
    final TargetRange range = notifier.weightGoal.range(target);
    final double trend = summary.weight!;
    final bool isHolding = notifier.weightGoal == WeightGoal.maintain;
    final String value;
    if (range.contains(trend)) {
      value = isHolding ? l10n.insideRange : l10n.reached;
    } else if (isHolding) {
      value = trend > range.upper
          ? l10n.weightAbove(weight: notifier.distanceText(trend - range.upper))
          : l10n.weightBelow(
              weight: notifier.distanceText(range.lower - trend),
            );
    } else {
      value = l10n.weightToGo(weight: notifier.distanceText(trend - target));
    }
    return (
      title: l10n.goalRow(
        weight: isHolding
            ? notifier.rangeText(l10n, range)
            : notifier.weightText(target, trailingZeros: false),
      ),
      value: value,
      onTap: openGoal,
    );
  }

  _RowContent _plan() {
    final double? planned = stats.plannedWeightOn(summary.today);
    final String value;
    if (planned == null) {
      value = l10n.setTargetDate;
    } else {
      final double difference = summary.weight! - planned;
      final String size = notifier.distanceText(difference);
      value = notifier.isShownAsZero(difference)
          ? l10n.onPlan
          : difference > 0
          ? l10n.weightAbove(weight: size)
          : l10n.weightBelow(weight: size);
    }
    return (title: l10n.comparedWithPlan, value: value, onTap: openGoal);
  }

  _RowContent _goalDate() {
    final TargetRange? range = notifier.effectiveTargetRange;
    final Duration? left = stats.timeToTargetRange(range);
    final String value;
    if (range == null) {
      value = l10n.setGoal;
    } else if (left == null) {
      value = l10n.notAtThisPace;
    } else if (left.isNegative) {
      value = l10n.reached;
    } else {
      value = l10n.aroundDay(day: words.day(summary.today.add(left)));
    }
    return (title: l10n.goalDate, value: value, onTap: openGoal);
  }

  static const int _daysOfMonthChange = 30;

  String _monthChange() {
    final double? change = stats.deltaWeightLastMonth;
    final int diaryDays = daysBetween(stats.db.firstDate, summary.today);
    // Before the first entry the curve only leads in.
    return change == null || diaryDays < _daysOfMonthChange
        ? l10n.notEnoughEntries
        : notifier.changeText(change);
  }

  _RowContent _extremes() {
    final bool isTrend = notifier.statsUseInterpolation;
    final double highest =
        (isTrend
                ? stats.globalMaxInterpolatedWeightDate
                : stats.globalMaxWeightDate)
            .weight!;
    final double lowest =
        (isTrend
                ? stats.globalMinInterpolatedWeightDate
                : stats.globalMinWeightDate)
            .weight!;
    return _trend(
      l10n.highestAndLowest,
      l10n.highestAndLowestValue(
        highest: notifier.weightText(highest, showUnit: false),
        lowest: notifier.weightText(lowest),
      ),
    );
  }
}
