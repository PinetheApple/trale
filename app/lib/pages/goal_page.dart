import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/pages/goal_setup_page.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/empty_state.dart';
import 'package:trale/widget/goal/goal_progress.dart';
import 'package:trale/widget/goal/goal_reached.dart';
import 'package:trale/widget/goal/holding_view.dart';
import 'package:trale/widget/log/log_sheet.dart';

/// Opens the goal, or the page to set one while there is none.
Future<void> openGoal(BuildContext context) =>
    openPage(context, goalEntryPage(context));

/// The page the goal is opened with.
Widget goalEntryPage(BuildContext context) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final bool needsSetup =
      notifier.effectiveTargetWeight == null && !MeasurementDatabase().isEmpty;
  return needsSetup ? const GoalSetupPage(isNew: true) : const GoalPage();
}

/// How far it is to the goal, or what to do once it is reached.
class GoalPage extends StatelessWidget {
  /// Creates the page.
  const GoalPage({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Measurement>>(
    stream: MeasurementDatabase().streamController.stream,
    builder: (BuildContext context, _) {
      final AppLocalizations l10n = context.l10n;
      final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
      final TodaySummary summary = TodaySummary.of(
        notifier,
        today: DateTime.now(),
      );
      final bool hasGoal =
          summary.weight != null && notifier.effectiveTargetWeight != null;
      return AppPage(
        title: l10n.goal,
        actions: <Widget>[
          if (hasGoal)
            TextButton(
              onPressed: () =>
                  openPage(context, const GoalSetupPage(isNew: false)),
              child: Text(l10n.edit),
            ),
        ],
        children: hasGoal
            ? <Widget>[_goal(notifier, summary)]
            : _withoutGoal(context, isEmpty: summary.weight == null),
      );
    },
  );

  Widget _goal(TraleNotifier notifier, TodaySummary summary) {
    if (notifier.weightGoal == WeightGoal.maintain) {
      return HoldingView(summary: summary);
    }
    return notifier.effectiveTargetRange!.contains(summary.weight!)
        ? const GoalReached()
        : GoalProgress(summary: summary);
  }

  List<Widget> _withoutGoal(BuildContext context, {required bool isEmpty}) {
    final AppLocalizations l10n = context.l10n;
    return <Widget>[
      if (isEmpty)
        EmptyState(
          title: l10n.goalNeedsEntryTitle,
          text: l10n.goalNeedsEntryText,
          buttonLabel: l10n.logFirstWeight,
          onPressed: () => showLogSheet(context),
        )
      else
        Padding(
          padding: const EdgeInsets.all(AppLayout.spaceLg),
          child: FilledButton(
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => const GoalSetupPage(isNew: true),
              ),
            ),
            child: Text(l10n.setGoal),
          ),
        ),
    ];
  }
}
