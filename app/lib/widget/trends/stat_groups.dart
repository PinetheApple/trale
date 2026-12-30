import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/forecast.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/pages/goal_page.dart';
import 'package:trale/pages/settings_profile.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/trends/forecast_text.dart';
import 'package:trale/widget/trends/weekday_bars.dart';
import 'package:trale/widget/weight_texts.dart';

/// A weight and its day, null without readings.
typedef _WeightDay = ({double? weight, DateTime? date});

/// All numbers of the period, below the question each group answers.
class StatGroups extends StatelessWidget {
  /// Creates the groups; [isCurrent] says whether the trend reaches today.
  const StatGroups({required this.isCurrent, super.key});

  /// Whether the trend reaches today.
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final MeasurementStats stats = MeasurementStats();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (isCurrent) ...<Widget>[
          const _ChangeGroup(),
          const _HeadingGroup(),
          GroupNote(context.l10n.estimatesNote),
        ],
        const _PeriodGroup(),
        if (!notifier.trendOnly && stats.nMeasurements > 0)
          WeekdayGroup(deviations: stats.weekdayDeviation),
        const EntriesGroup(),
      ],
    );
  }
}

class _ChangeGroup extends StatelessWidget {
  const _ChangeGroup();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final MeasurementStats stats = MeasurementStats();
    return RowGroup(
      title: l10n.changeGroup,
      children: <Widget>[
        _changeRow(context, l10n.lastSevenDays, stats.changeOverDays(7)),
        _changeRow(
          context,
          l10n.lastThirtyDays,
          stats.changeOverDays(StatsRange.lastMonth.days!),
        ),
        if (stats.changeOverDays(StatsRange.lastYear.days!)
            case final double change)
          _changeRow(context, l10n.lastYearDays, change),
        ?_periodRow(context),
        _paceRow(context),
        AppListRow(
          title: l10n.energyBalance,
          value: l10n.energyPerDay(kcal: signedText(stats.dailyDeficit)),
        ),
      ],
    );
  }

  Widget _changeRow(BuildContext context, String title, double? change) =>
      AppListRow(
        title: title,
        value: change == null
            ? context.l10n.notEnoughEntries
            : Provider.of<TraleNotifier>(context).changeText(change),
      );

  /// The whole period, unless a row above has the same days.
  Widget? _periodRow(BuildContext context) {
    final StatsRange range = Provider.of<TraleNotifier>(context).statsRange;
    final MeasurementStats stats = MeasurementStats();
    final double? change = stats.totalChange;
    if (change == null ||
        range == StatsRange.lastMonth ||
        range == StatsRange.lastYear) {
      return null;
    }
    final DateWords words = DateWords.of(context);
    if (DateUtils.isSameDay(stats.toDate, words.today)) {
      return _changeRow(
        context,
        context.l10n.sinceDay(day: words.day(stats.fromDate)),
        change,
      );
    }
    final ({String from, String to}) days = words.range(
      stats.fromDate,
      stats.toDate,
    );
    return _changeRow(
      context,
      context.l10n.dayRange(from: days.from, to: days.to),
      change,
    );
  }

  Widget _paceRow(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final MeasurementStats stats = MeasurementStats();
    return AppListRow(
      title: l10n.pace,
      subtitle: l10n.pacePerMonth(
        change: notifier.changeText(stats.monthlyTrend),
        percent: percentText(stats.weeklyTrendPercent!),
      ),
      value: l10n.pacePerWeek(change: notifier.changeText(stats.weeklyTrend)),
    );
  }
}

class _HeadingGroup extends StatelessWidget {
  const _HeadingGroup();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final MeasurementStats stats = MeasurementStats();
    return RowGroup(
      title: l10n.headingGroup,
      children: <Widget>[
        AppListRow(
          title: l10n.inAWeek,
          value: notifier.weightText(stats.weightInOneWeek!),
        ),
        AppListRow(
          title: l10n.inAMonth,
          value: notifier.weightText(stats.weightInOneMonth!),
        ),
        AppListRow(
          title: notifier.goalTitle(l10n) ?? l10n.setGoal,
          value: _forecast(context, notifier.effectiveTargetRange),
          onTap: () => openGoal(context),
          showChevron: true,
        ),
      ],
    );
  }

  String? _forecast(BuildContext context, TargetRange? range) {
    if (range == null) {
      return null;
    }
    final GoalForecast forecast = MeasurementStats().forecastTo(range)!;
    return range.isBounded && forecast is ForecastReached
        ? context.l10n.insideRange
        : forecast.text(context.l10n, DateWords.of(context));
  }
}

class _PeriodGroup extends StatelessWidget {
  const _PeriodGroup();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool hasReadings = MeasurementStats().nMeasurements > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        RowGroup(
          title: l10n.periodGroup,
          children: <Widget>[
            if (hasReadings)
              ..._numbers(context)
            else
              GroupNote(l10n.noWeighInsInPeriod),
            ?_bmiRow(context),
          ],
        ),
      ],
    );
  }

  List<Widget> _numbers(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final MeasurementStats stats = MeasurementStats();
    final bool isTrend = notifier.statsShowTrend;
    Widget extreme(String title, _WeightDay value) => AppListRow(
      title: title,
      subtitle: DateWords.of(context).day(value.date!),
      value: notifier.weightText(value.weight!),
    );
    return <Widget>[
      extreme(
        l10n.lowest,
        isTrend ? stats.minInterpolatedWeightDate : stats.minWeightDate,
      ),
      extreme(
        l10n.highest,
        isTrend ? stats.maxInterpolatedWeightDate : stats.maxWeightDate,
      ),
      AppListRow(
        title: l10n.average,
        subtitle: l10n.medianValue(
          weight: notifier.weightText(
            isTrend ? stats.medianInterpolatedWeight : stats.medianWeight!,
          ),
        ),
        value: notifier.weightText(
          isTrend ? stats.meanInterpolatedWeight : stats.meanWeight!,
        ),
      ),
      if (!notifier.trendOnly)
        AppListRow(
          title: l10n.dailySwing,
          value: notifier.swingText(stats.std!),
        ),
    ];
  }

  /// The body mass index of today, null while the trend does not reach it.
  Widget? _bmiRow(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final double? height = notifier.userHeight;
    if (height == null) {
      return AppListRow(
        title: l10n.bmi,
        value: l10n.addYourHeight,
        onTap: () => openPage(context, const ProfileSettingsPage()),
        showChevron: true,
      );
    }
    final double? bmi = MeasurementStats().bmiAt(height);
    return bmi == null
        ? null
        : AppListRow(
            title: l10n.bmi,
            subtitle: l10n.fromYourHeight(height: notifier.heightText(height)),
            value: bmi.toStringAsFixed(1),
          );
  }
}

/// What the diary holds, whatever the period.
class EntriesGroup extends StatelessWidget {
  /// Creates the group.
  const EntriesGroup({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final MeasurementStats stats = MeasurementStats();
    final DateWords words = DateWords.of(context);
    final DateTime first = stats.db.firstDate;
    final int daysInARow = stats.globalCurrentStreak.inDays;
    return RowGroup(
      title: l10n.entriesGroup,
      children: <Widget>[
        AppListRow(title: l10n.weighIns, value: '${stats.globalNMeasurements}'),
        AppListRow(
          title: l10n.entriesPerWeek,
          value: stats.globalFrequency!.toStringAsFixed(1),
        ),
        AppListRow(
          title: l10n.daysInARow,
          subtitle: daysInARow == 0
              ? null
              : l10n.daysInARowNow(count: daysInARow),
          value: '${stats.globalMaxStreak.inDays}',
        ),
        AppListRow(
          title: l10n.longestGapRow,
          value: l10n.dayCount(count: stats.globalLongestGap.inDays),
        ),
        AppListRow(
          title: l10n.firstEntry,
          subtitle: l10n.daysAgo(count: daysBetween(first, words.today)),
          value: words.day(first),
        ),
      ],
    );
  }
}
