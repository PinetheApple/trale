import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/forecast.dart';
import 'package:trale/core/goal_draft.dart';
import 'package:trale/core/goal_milestones.dart';
import 'package:trale/core/goal_plan.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/pages/goal_setup_page.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/goal/goal_ruler.dart';
import 'package:trale/widget/goal/labelled_number.dart';
import 'package:trale/widget/goal/milestone_texts.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/trends/forecast_text.dart';
import 'package:trale/widget/weight_texts.dart';

/// The way to the goal: how far it is, when it ends and how the plan holds.
class GoalProgress extends StatelessWidget {
  /// Creates the view of [summary], which has a weight and is not there yet.
  const GoalProgress({required this.summary, super.key});

  /// What Today shows.
  final TodaySummary summary;

  /// When the goal is reached, null while the trend does not reach today.
  GoalForecast? _forecast(TraleNotifier notifier) =>
      summary.state == TodayState.current
      ? MeasurementStats().forecastTo(notifier.effectiveTargetRange!)
      : null;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final double target = notifier.effectiveTargetWeight!;
    final GoalForecast? forecast = _forecast(notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LabelledNumber(
          label: l10n.goalSummary(
            goal: notifier.weightGoal == WeightGoal.lose
                ? l10n.looseWeight
                : l10n.gainWeight,
            weight: notifier.weightText(target, trailingZeros: false),
          ),
          value: notifier.weightText(
            (summary.weight! - target).abs(),
            showUnit: false,
          ),
          unit: l10n.unitToGo(unit: notifier.unit.name),
        ),
        const SizedBox(height: AppLayout.spaceMd),
        GoalRuler(marks: _marks(context, target), trend: summary.weight!),
        RowGroup(children: _rows(context, forecast)),
        if (_isBehind(notifier, forecast) && !notifier.keepsPlan)
          _choices(context, forecast),
      ],
    );
  }

  List<GoalMark> _marks(BuildContext context, double target) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DateWords words = DateWords.of(context);
    final GoalMilestones? milestones = GoalMilestones.of(notifier);
    GoalMark ahead(double weight) => (
      weight: weight,
      label: notifier.markText(weight),
      note: weight == target
          ? l10n.yourGoal
          : l10n.weightToGo(
              weight: notifier.distanceText(summary.weight! - weight),
            ),
      isReached: false,
    );
    if (milestones == null) {
      return <GoalMark>[ahead(target)];
    }
    return <GoalMark>[
      (
        weight: milestones.journey.startWeight,
        label: l10n.goalStart,
        note: words.day(milestones.journey.startDay),
        isReached: true,
      ),
      for (final Milestone milestone in milestones.reached)
        (
          weight: milestone.weight,
          label: notifier.markText(milestone.weight),
          note: words.day(milestone.day),
          isReached: true,
        ),
      for (final double weight in milestones.ahead) ahead(weight),
    ];
  }

  List<Widget> _rows(BuildContext context, GoalForecast? forecast) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DateWords words = DateWords.of(context);
    final double? covered = summary.state == TodayState.current
        ? MeasurementStats().targetProgress
        : null;
    final DateTime? date = notifier.userTargetWeightDate;
    return <Widget>[
      if (covered != null)
        AppListRow(
          title: l10n.coveredSoFar,
          value: wholePercentText(100 * covered),
        ),
      if (forecast != null)
        AppListRow(title: l10n.atThisPace, value: forecast.text(l10n, words)),
      if (date == null)
        AppListRow(
          title: l10n.setTargetDate,
          onTap: () => _moveDate(context, forecast),
          showChevron: true,
        )
      else ...<Widget>[
        AppListRow(
          title: l10n.yourDate,
          subtitle: _daysLeft(date) > 0 ? null : l10n.dateHasPassed,
          value: words.day(date),
          onTap: () => _moveDate(context, forecast),
          showChevron: true,
        ),
        ..._planRows(context, date),
      ],
    ];
  }

  int _daysLeft(DateTime date) => daysBetween(summary.today, date);

  List<Widget> _planRows(BuildContext context, DateTime date) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final MeasurementStats stats = MeasurementStats();
    final double? planned = stats.plannedWeightOn(summary.today);
    final int days = _daysLeft(date);
    if (summary.state != TodayState.current || planned == null || days <= 0) {
      return const <Widget>[];
    }
    return <Widget>[
      AppListRow(
        title: l10n.comparedWithPlan,
        subtitle: l10n.chartPlan(weight: notifier.weightText(planned)),
        value:
            notifier.comparedText(l10n, summary.weight!, planned) ??
            l10n.onPlan,
      ),
      AppListRow(
        title: l10n.paceToHitDate,
        subtitle: l10n.paceNow(
          pace: l10n.pacePerWeek(
            change: notifier.signedPaceText(stats.weeklyTrend),
          ),
        ),
        value: l10n.pacePerWeek(
          change: notifier.signedPaceText(
            pacePerWeek(
              notifier.effectiveTargetWeight! - summary.weight!,
              days: days,
            ),
          ),
        ),
      ),
    ];
  }

  /// Whether even the fastest likely pace misses the date.
  bool _isBehind(TraleNotifier notifier, GoalForecast? forecast) {
    final DateTime? date = notifier.userTargetWeightDate;
    if (date == null || forecast == null) {
      return false;
    }
    return _daysLeft(date) <= 0 ||
        switch (forecast) {
          ForecastRange(:final int earliest) => earliest > _daysLeft(date),
          ForecastNotHeading() || ForecastTooFar() => true,
          ForecastReached() || ForecastTooEarly() => false,
        };
  }

  Widget _choices(BuildContext context, GoalForecast? forecast) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppLayout.spaceLg,
      AppLayout.spaceMd,
      AppLayout.spaceLg,
      0,
    ),
    child: Row(
      spacing: AppLayout.spaceSm,
      children: <Widget>[
        Expanded(
          child: ElevatedButton(
            onPressed: () => _moveDate(context, forecast),
            child: Text(context.l10n.moveTheDate, textAlign: TextAlign.center),
          ),
        ),
        Expanded(
          child: ElevatedButton(
            onPressed: Provider.of<TraleNotifier>(
              context,
              listen: false,
            ).keepPlan,
            child: Text(context.l10n.keepThePlan, textAlign: TextAlign.center),
          ),
        ),
      ],
    ),
  );

  /// Lets the user choose a date, starting at the one the pace leads to.
  Future<void> _moveDate(BuildContext context, GoalForecast? forecast) async {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    final DateTime? date = notifier.userTargetWeightDate;
    final DateTime? expected = switch (forecast) {
      ForecastRange(:final int earliest, :final int? latest) => dayAfter(
        summary.today,
        latest ?? earliest,
      ),
      _ => null,
    };
    final DateTime? chosen = await showGoalDateSheet(
      context,
      selected: _isBehind(notifier, forecast) || date == null
          ? expected ?? _byDefaultPace(notifier)
          : date,
    );
    if (chosen != null) {
      notifier.userTargetWeightDate = chosen;
      MeasurementDatabase().fireStream();
    }
  }

  DateTime _byDefaultPace(TraleNotifier notifier) =>
      const GoalSchedule.at(defaultPacePerWeek).dateFor(
        notifier.effectiveTargetWeight!,
        start: (day: summary.today, weight: summary.weight!),
        today: summary.today,
      );
}
