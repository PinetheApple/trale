import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/goal_draft.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/milestone_plan.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/core/weight_input.dart';
import 'package:trale/pages/goal_page.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_message.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/choice_control.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/goal/milestone_texts.dart';
import 'package:trale/widget/goal/pace_sheet.dart';
import 'package:trale/widget/goal/target_limit.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/log/day_sheet.dart';
import 'package:trale/widget/log/entry_actions.dart';
import 'package:trale/widget/log/weight_editor.dart';
import 'package:trale/widget/weight_texts.dart';

/// Sets the goal: what to do, the target, and a plan with a date.
class GoalSetupPage extends StatefulWidget {
  /// Changes the goal in use, or sets a new one if [isNew]. The diary needs an
  /// entry.
  const GoalSetupPage({required this.isNew, this.firstGoal, super.key});

  /// Whether the goal in use, if there is one, does not count any more.
  final bool isNew;

  /// What the user wants to do, if they said so in the first run, which goes on
  /// once the goal is saved.
  final WeightGoal? firstGoal;

  @override
  State<GoalSetupPage> createState() => _GoalSetupPageState();
}

class _GoalSetupPageState extends State<GoalSetupPage> {
  final DateTime _today = DateTime.now();

  TraleNotifier get _notifier =>
      Provider.of<TraleNotifier>(context, listen: false);

  double get _step => _notifier.unit.stepInKg(_notifier.unitPrecision);

  /// The trend in kg, which every goal is judged by.
  late final double _trend = TodaySummary.of(_notifier, today: _today).weight!;

  late WeightGoal _goal =
      widget.firstGoal ??
      (widget.isNew ? WeightGoal.lose : _notifier.weightGoal);

  /// The target in kg, exactly the stored one until it is changed.
  late double _target = widget.isNew
      ? (_trend / _step).round() * _step
      : _notifier.userTargetWeight!;
  WeightInput? _input;

  /// The start chosen by the user, null for the one that fits the goal.
  GoalStart? _chosenStart;

  /// When to reach the goal, null without a plan.
  late GoalSchedule? _schedule = switch (_notifier.userTargetWeightDate) {
    final DateTime date when !widget.isNew => GoalSchedule.by(date),
    _ => null,
  };

  late MilestoneStep _milestoneStep = _notifier.milestoneStep;

  /// Whether the goal is still the stored one, which keeps its start.
  bool get _isUnchanged =>
      !widget.isNew &&
      _goal == _notifier.weightGoal &&
      _target == _notifier.userTargetWeight;

  GoalStart get _start =>
      _chosenStart ??
      (_isUnchanged ? _startOn(_notifier.userTargetWeightSetDate) : null) ??
      _startOn(MeasurementDatabase().lastDate)!;

  GoalStart? _startOn(DateTime? day) {
    final double? weight = day == null
        ? null
        : MeasurementInterpolation().measurementForDay(day);
    return weight == null ? null : (day: day!, weight: weight);
  }

  /// Whether [weight] in kg still has the target ahead.
  bool _isAhead(double weight) => switch (_goal) {
    WeightGoal.lose => _target < weight,
    WeightGoal.maintain => true,
    WeightGoal.gain => _target > weight,
  };

  bool get _isTooLow => _goal.isTooLow(_target, height: _notifier.userHeight);

  bool get _hasPlan => _schedule != null && _goal != WeightGoal.maintain;

  bool get _canSave =>
      _input?.text != '' &&
      !_isTooLow &&
      (_isUnchanged || _isAhead(_trend)) &&
      (!_hasPlan || _isAhead(_start.weight));

  void _save() {
    _notifier.saveGoal(
      _goal,
      target: _target,
      start: _start.day,
      date: _hasPlan
          ? _schedule!.dateFor(_target, start: _start, today: _today)
          : null,
      step: _goal == WeightGoal.maintain ? null : _milestoneStep,
    );
    if (widget.firstGoal != null) {
      Navigator.of(context).pop(true);
    } else if (widget.isNew) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const GoalPage()),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  /// Leaves both this page and that of the goal.
  void _remove() {
    removeGoalWithUndo(context);
    final NavigatorState navigator = Navigator.of(context)..pop();
    // Beside the settings, that page is the first one.
    if (navigator.canPop()) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return AppPage(
      title: l10n.goal,
      children: <Widget>[
        _question(l10n.whatToDo),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
          child: SegmentedControl<WeightGoal>(
            options: WeightGoal.values,
            selected: _goal,
            labelOf: (WeightGoal goal) => switch (goal) {
              WeightGoal.lose => l10n.goalLose,
              WeightGoal.maintain => l10n.goalHold,
              WeightGoal.gain => l10n.goalGain,
            },
            onSelected: (WeightGoal goal) => setState(() => _goal = goal),
          ),
        ),
        _question(
          _goal == WeightGoal.maintain ? l10n.weightToHold : l10n.targetWeight,
        ),
        WeightEditor(
          weight: _target,
          input: _input,
          trend: _trend,
          isInvalid: _isTooLow,
          semanticLabel: l10n.targetWeight,
          onWeight: (double weight) => setState(() => _target = weight),
          onInput: (WeightInput? input) => setState(() => _input = input),
        ),
        if (_isTooLow)
          TargetLimit(goal: _goal, lowest: _lowestTarget)
        else
          ?_hint(l10n, notifier),
        if (_goal != WeightGoal.maintain && !_isTooLow) ..._plan(context),
        _buttons(l10n, notifier),
      ],
    );
  }

  double get _lowestTarget =>
      _goal.lowestTarget(height: _notifier.userHeight, step: _step);

  Widget _question(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppLayout.spaceLg,
      AppLayout.spaceLg,
      AppLayout.spaceLg,
      AppLayout.spaceSm,
    ),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );

  Widget? _hint(AppLocalizations l10n, TraleNotifier notifier) {
    if (_goal == WeightGoal.maintain) {
      return GroupNote(
        l10n.holdRange(range: notifier.rangeText(l10n, _goal.range(_target))),
      );
    }
    if (_isUnchanged || _isAhead(_trend)) {
      return null;
    }
    final String trend = notifier.weightText(_trend);
    return GroupNote(
      _goal == WeightGoal.lose
          ? l10n.targetNotBelow(weight: trend)
          : l10n.targetNotAbove(weight: trend),
    );
  }

  List<Widget> _plan(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final GoalSchedule? schedule = _schedule;
    final GoalStart start = _start;
    return <Widget>[
      RowGroup(
        children: <Widget>[
          SwitchRow(
            title: l10n.planWithDate,
            value: schedule != null,
            onChanged: (bool hasPlan) => setState(
              () => _schedule = hasPlan
                  ? const GoalSchedule.at(defaultPacePerWeek)
                  : null,
            ),
          ),
          if (schedule != null) ..._planRows(context, schedule, start),
          AppListRow(
            title: l10n.milestones,
            value: _stepText(_milestoneStep),
            onTap: _chooseStep,
            showChevron: true,
          ),
        ],
      ),
      if (schedule != null)
        GroupNote(
          _isAhead(start.weight) ? l10n.planExplanation : l10n.startPastTarget,
        ),
    ];
  }

  List<Widget> _planRows(
    BuildContext context,
    GoalSchedule schedule,
    GoalStart start,
  ) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DateWords words = DateWords.of(context);
    final DateTime date = schedule.dateFor(
      _target,
      start: start,
      today: _today,
    );
    final double pace = schedule.paceFor(_target, start: start, today: _today);
    return <Widget>[
      AppListRow(
        title: l10n.date,
        value: words.day(date),
        onTap: () => _chooseDate(date),
        showChevron: true,
      ),
      AppListRow(
        title: l10n.pace,
        value: l10n.pacePerWeek(change: notifier.paceText(pace)),
        onTap: () => _choosePace(pace),
        showChevron: true,
      ),
      AppListRow(
        title: l10n.goalStart,
        value: l10n.goalStartValue(
          day: words.day(start.day),
          weight: notifier.weightText(start.weight),
        ),
        onTap: () => _chooseStart(start.day),
        showChevron: true,
      ),
    ];
  }

  String _stepText(MilestoneStep step) {
    final TraleUnit unit = _notifier.unit;
    return context.l10n.milestoneEvery(
      size: _notifier.markText(step.sizeIn(unit) * unit.scaling),
    );
  }

  Future<void> _chooseStep() async {
    final MilestoneStep? chosen = await showChoiceSheet<MilestoneStep>(
      context,
      title: context.l10n.milestones,
      options: MilestoneStep.values,
      selected: _milestoneStep,
      labelOf: _stepText,
    );
    if (chosen != null && mounted) {
      setState(() => _milestoneStep = chosen);
    }
  }

  Future<void> _chooseDate(DateTime date) async {
    final DateTime? chosen = await showGoalDateSheet(context, selected: date);
    if (chosen != null && mounted) {
      setState(() => _schedule = GoalSchedule.by(chosen));
    }
  }

  Future<void> _choosePace(double pace) async {
    final double? chosen = await showPaceSheet(context, pace: pace);
    if (chosen != null && mounted) {
      setState(() => _schedule = GoalSchedule.at(chosen));
    }
  }

  Future<void> _chooseStart(DateTime day) async {
    final DateTime? chosen = await showDaySheet(
      context,
      title: context.l10n.goalStart,
      confirmLabel: (String day) => context.l10n.useDay(day: day),
      selected: day,
      firstDay: MeasurementDatabase().firstDate,
      needsEntry: true,
    );
    if (chosen != null && mounted) {
      setState(() => _chosenStart = _startOn(chosen));
    }
  }

  Widget _buttons(AppLocalizations l10n, TraleNotifier notifier) {
    final Widget save = FilledButton(
      onPressed: _canSave ? _save : null,
      child: Text(l10n.saveGoal),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.spaceLg,
        AppLayout.spaceMd,
        AppLayout.spaceLg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppLayout.spaceSm,
        children: <Widget>[
          if (_isTooLow)
            Row(
              spacing: AppLayout.spaceSm,
              children: <Widget>[
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => setState(() {
                      _target = _lowestTarget;
                      _input = null;
                    }),
                    child: Text(
                      l10n.useWeight(
                        weight: notifier.weightText(_lowestTarget),
                      ),
                    ),
                  ),
                ),
                Expanded(child: save),
              ],
            )
          else
            save,
          if (!widget.isNew)
            ElevatedButton(onPressed: _remove, child: Text(l10n.noGoalForNow)),
        ],
      ),
    );
  }
}

/// Lets the user choose a day from tomorrow on to reach the goal by.
Future<DateTime?> showGoalDateSheet(
  BuildContext context, {
  required DateTime selected,
}) {
  final DateTime today = DateTime.now();
  final DateTime last = DateTime(
    today.year + _maxPlanYears,
    today.month,
    today.day,
  );
  return showDaySheet(
    context,
    title: context.l10n.goalDate,
    confirmLabel: (String day) => context.l10n.useDay(day: day),
    selected: selected,
    firstDay: dayAfter(today, 1),
    // A slow pace can take longer.
    lastDay: selected.isAfter(last) ? selected : last,
  );
}

/// Years ahead a goal can be planned for.
const int _maxPlanYears = 5;

/// Goes on without a goal and offers to take it back.
void removeGoalWithUndo(BuildContext context) {
  final BuildContext lasting = lastingContext(context);
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  )..removeGoal();
  showAppMessage(
    lasting,
    text: context.l10n.goalRemoved,
    actionLabel: context.l10n.undo,
    onAction: () {
      notifier.targetWeightEnabled = true;
      MeasurementDatabase().fireStream();
    },
  );
}
