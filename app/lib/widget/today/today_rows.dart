import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/body_database.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/goal_milestones.dart';
import 'package:trale/core/goal_plan.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/milestone_plan.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/today_row.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/pages/goal_page.dart';
import 'package:trale/pages/settings_profile.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/body/body_texts.dart';
import 'package:trale/widget/goal/milestone_texts.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/today/today_row_name.dart';
import 'package:trale/widget/trends/forecast_text.dart';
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
    required this.onOpenBody,
    super.key,
  });

  /// What Today shows.
  final TodaySummary summary;

  /// Opens the diary at a day.
  final ValueChanged<DateTime> onOpenDay;

  /// Opens the statistics.
  final VoidCallback onOpenTrends;

  /// Opens the measurements of the body.
  final VoidCallback onOpenBody;

  /// Rows that say something without a trend that reaches today.
  static const Set<TodayRow> _withoutTrend = <TodayRow>{
    TodayRow.lastReading,
    TodayRow.waist,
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
      bmi: MeasurementStats().bmiAt(notifier.userHeight),
      openDay: onOpenDay,
      openTrends: onOpenTrends,
      openBody: onOpenBody,
      openGoal: () => openGoal(context),
      openProfile: () => openPage(context, const ProfileSettingsPage()),
    );
    return RowGroup(
      children: <Widget>[
        for (final TodayRow row in notifier.todayRows)
          if ((summary.state == TodayState.current ||
                  _withoutTrend.contains(row)) &&
              !(notifier.trendOnly && row == TodayRow.lastReading) &&
              !(row == TodayRow.goal &&
                  notifier.todayRows.contains(TodayRow.milestone) &&
                  contents.showsGoalTwice))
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
    required this.openBody,
    required this.openGoal,
    required this.openProfile,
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
  final VoidCallback openBody;
  final VoidCallback openGoal;
  final VoidCallback openProfile;

  _RowContent of(TodayRow row) => switch (row) {
    TodayRow.lastReading => _lastReading(),
    TodayRow.pace => _trend(
      l10n.pace,
      l10n.pacePerWeek(change: notifier.changeText(stats.weeklyTrend)),
    ),
    TodayRow.milestone => _milestone(),
    TodayRow.goal => _goal(),
    TodayRow.plan => _plan(),
    TodayRow.goalDate => _goalDate(),
    TodayRow.monthChange => _trend(l10n.lastThirtyDays, _monthChange()),
    TodayRow.energyBalance => _trend(
      l10n.energyBalance,
      l10n.energyPerDay(kcal: signedText(stats.dailyDeficit)),
    ),
    TodayRow.bmi => (
      title: l10n.bmi,
      value: bmi?.toStringAsFixed(1) ?? l10n.addYourHeight,
      onTap: bmi == null ? openProfile : openTrends,
    ),
    TodayRow.waist => _waist(),
    TodayRow.extremes => _extremes(),
  };

  _RowContent _trend(String title, String value) =>
      (title: title, value: value, onTap: openTrends);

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

  /// The next milestone, or the goal once there is none before it.
  _RowContent _milestone() {
    final GoalMilestones? milestones = GoalMilestones.of(notifier);
    final double? next = milestones?.ahead.firstOrNull;
    if (next == null || next == notifier.effectiveTargetWeight) {
      return _goal();
    }
    final double trend = summary.weight!;
    // Between two entries the estimate can already be past it.
    final double left =
        isPast(trend, next, isLosing: milestones!.journey.isLosing)
        ? 0
        : trend - next;
    return (
      title: l10n.nextMilestone(weight: notifier.markText(next)),
      value: l10n.weightToGo(weight: notifier.distanceText(left)),
      onTap: openGoal,
    );
  }

  /// Whether the row of the next milestone says the same as that of the goal.
  bool get showsGoalTwice => _milestone().title == _goal().title;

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
      value =
          notifier.comparedText(
            l10n,
            trend,
            trend > range.upper ? range.upper : range.lower,
          ) ??
          l10n.insideRange;
    } else {
      value = l10n.weightToGo(weight: notifier.distanceText(trend - target));
    }
    return (title: notifier.goalTitle(l10n)!, value: value, onTap: openGoal);
  }

  _RowContent _plan() {
    final double? planned = stats.plannedWeightOn(summary.today);
    return (
      title: l10n.comparedWithPlan,
      value: planned == null
          ? l10n.setTargetDate
          : notifier.comparedText(l10n, summary.weight!, planned) ??
                l10n.onPlan,
      onTap: openGoal,
    );
  }

  _RowContent _goalDate() {
    final TargetRange? range = notifier.effectiveTargetRange;
    return (
      title: l10n.goalDate,
      value: range == null
          ? l10n.setGoal
          : stats.forecastTo(range)!.text(l10n, words),
      onTap: openGoal,
    );
  }

  String _monthChange() {
    final double? change = stats.changeOverDays(StatsRange.lastMonth.days!);
    return change == null ? l10n.notEnoughEntries : notifier.changeText(change);
  }

  _RowContent _waist() {
    final BodyMeasurement? last = BodyDatabase().of(BodyPart.waist).firstOrNull;
    return (
      title: TodayRow.waist.title(l10n),
      value: last == null
          ? l10n.notMeasuredYet
          : notifier.bodyValue(BodyPart.waist, last.value),
      onTap: openBody,
    );
  }

  _RowContent _extremes() {
    final bool isTrend = notifier.statsShowTrend;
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
