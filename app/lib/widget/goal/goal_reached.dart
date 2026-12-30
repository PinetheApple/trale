import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/goal_draft.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/pages/goal_setup_page.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/big_number.dart';
import 'package:trale/widget/goal/labelled_number.dart';
import 'package:trale/widget/weight_texts.dart';

/// The goal once the trend is there, with three ways to go on.
class GoalReached extends StatelessWidget {
  /// Creates the view of the goal in use.
  const GoalReached({super.key});

  /// Weeks from which a time is told in weeks.
  static const int _minWeeks = 2;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final double target = notifier.effectiveTargetWeight!;
    final double centre = _centreToHold(notifier, target);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LabelledNumber(
          label: l10n.goalReachedTitle,
          value: notifier.weightText(target, showUnit: false),
          unit: notifier.unit.name,
          size: BigNumberSize.large,
        ),
        Padding(
          padding: const EdgeInsets.all(AppLayout.spaceLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppLayout.spaceSm,
            children: <Widget>[
              Text(
                <String>[
                  ?_duration(l10n, notifier.userTargetWeightSetDate),
                  l10n.whatNext,
                ].join(' '),
                style: Theme.of(context).textTheme.sentence,
              ),
              const SizedBox(height: AppLayout.spaceXs),
              FilledButton(
                onPressed: () => notifier.saveGoal(
                  WeightGoal.maintain,
                  target: centre,
                  start: MeasurementDatabase().lastDate,
                ),
                child: Text(
                  l10n.holdSummary(
                    weight: notifier.weightText(centre, trailingZeros: false),
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => const GoalSetupPage(isNew: true),
                  ),
                ),
                child: Text(l10n.setNewGoal),
              ),
              ElevatedButton(
                onPressed: () {
                  removeGoalWithUndo(context);
                  Navigator.of(context).maybePop();
                },
                child: Text(l10n.noGoalForNow),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The target, or more where the range around it would lead below the limit.
  double _centreToHold(TraleNotifier notifier, double target) =>
      WeightGoal.maintain.isTooLow(target, height: notifier.userHeight)
      ? WeightGoal.maintain.lowestTarget(
          height: notifier.userHeight,
          step: notifier.unit.stepInKg(notifier.unitPrecision),
        )
      : target;

  String? _duration(AppLocalizations l10n, DateTime? start) {
    if (start == null) {
      return null;
    }
    final int days = daysBetween(start, DateTime.now());
    final int weeks = (days / DateTime.daysPerWeek).round();
    return days == 0
        ? null
        : weeks < _minWeeks
        ? l10n.goalTookDays(count: days)
        : l10n.goalTookWeeks(count: weeks);
  }
}
