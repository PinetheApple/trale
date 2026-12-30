import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/widget/weight_picker.dart';

/// Content padding of the dialog.
///
/// The ruler's stepper buttons already sit their usual
/// [QPLayout.smallPadding] away from the ruler above, so the dialog
/// contributes only the other half of the [QPLayout.padding] used as inner
/// padding elsewhere, e.g. on the stats screen. Without the override the two
/// would stack and the gap below the ruler would be more than twice as wide
/// as everywhere else.
const EdgeInsets _weightDialogContentPadding = EdgeInsets.only(
  left: QPLayout.padding,
  top: QPLayout.padding,
  right: QPLayout.padding,
  bottom: QPLayout.smallPadding,
);

/// Actions padding of the dialog.
///
/// Repeats [QPDialog]'s own default, which the content override above would
/// otherwise leave looking lopsided.
const EdgeInsets _weightDialogActionsPadding = EdgeInsets.only(
  left: QPLayout.padding,
  right: QPLayout.padding,
  bottom: QPLayout.padding - QPLayout.smallPadding / 2,
);

/// Opens the dialog to set the target weight and the goal.
Future<bool> showTargetWeightDialog({
  required BuildContext context,
  required double weight,
}) async {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );

  // On the ruler's grid, so that saving without scrolling stores what it shows.
  final double initialSliderValue = notifier.unit.doubleToPrecision(
    weight / notifier.unit.scaling,
    notifier.unitPrecision,
  );
  double currentSliderValue = initialSliderValue;
  WeightGoal goal = notifier.weightGoal;

  final Widget content = StatefulBuilder(
    builder: (BuildContext context, StateSetter setState) {
      final Color tileColor = Theme.of(context).colorScheme.surfaceBright;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          QPWidgetGroup(
            children: <Widget>[
              QPGroupedWidget(
                color: Theme.of(context).colorScheme.surfaceBright,
                child: Padding(
                  padding: const EdgeInsets.all(QPLayout.padding),
                  child: Text(
                    context.l10n.targetWeightMotivation,
                    style: Theme.of(context).textTheme.bodyMedium!.apply(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.justify,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QPLayout.padding),
          RulerPicker(
            onValueChange: (num newValue) {
              currentSliderValue = newValue.toDouble();
              setState(() {});
            },
            value: currentSliderValue,
            // Same grid as the log sheet, so that the precision
            // setting reaches both rulers and the typed value can always be
            // shown by the ruler it is entered on.
            ticksPerStep:
                notifier.unitPrecision.ticksPerStep ??
                notifier.unit.ticksPerStep,
          ),
          // No gap here: the stepper row below the ruler already brings its
          // own bottom margin, which adds up to the usual QPLayout.padding.
          QPWidgetGroup(
            children: <Widget>[
              QPGroupedListTile(
                color: tileColor,
                dense: true,
                leading: PPIcon(goal.icon, context),
                title: Text(
                  goal.nameLong(context),
                  style: Theme.of(context).textTheme.bodyLarge,
                  maxLines: 1,
                ),
                subtitle: Text(
                  context.l10n.weightGoalSubtitle,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              QPGroupedWidget(
                color: tileColor,
                child: Padding(
                  padding: const EdgeInsets.all(QPLayout.smallPadding),
                  child: QPButtonGroup<WeightGoal>(
                    expanded: true,
                    items: WeightGoal.values,
                    selected: goal,
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    tooltipBuilder: (WeightGoal value) =>
                        value.nameLong(context),
                    labelBuilder:
                        (BuildContext context, WeightGoal value, bool active) =>
                            Icon(value.selectorIcon(active: active)),
                    onSelected: (WeightGoal value) =>
                        setState(() => goal = value),
                  ),
                ),
              ),
              if (goal == WeightGoal.maintain)
                QPGroupedListTile(
                  color: tileColor,
                  dense: true,
                  title: Text(
                    context.l10n.targetRange,
                    style: Theme.of(context).textTheme.bodyLarge,
                    maxLines: 1,
                  ),
                  trailing: Text(
                    notifier.unit.maintainTargetToString(
                      currentSliderValue * notifier.unit.scaling,
                      notifier.unitPrecision,
                    ),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
            ],
          ),
        ],
      );
    },
  );

  final bool accepted =
      await showDialog<bool>(
        barrierDismissible: false,
        context: context,
        builder: (BuildContext context) {
          return QPDialog(
            title: context.l10n.targetWeight,
            content: SingleChildScrollView(child: content),
            contentPadding: _weightDialogContentPadding,
            actionsPadding: _weightDialogActionsPadding,
            actions: _actions(context, () {
              // In order to make our contribution to prevention, no target
              // weight below 50 kg / 110 lb / 7.9 st is possible.

              double minWeight;
              if (notifier.userHeight != null) {
                // /100 is to convert userHeight from cm to m
                // Here, the minWeight corresponds to BMI=18.5
                minWeight =
                    18.5 *
                    (notifier.userHeight! / 100) *
                    (notifier.userHeight! / 100);
              } else {
                minWeight = 50;
              }
              // For the maintain goal the lower end of its range counts.
              final double centre = currentSliderValue * notifier.unit.scaling;
              final double lowestTarget = goal == WeightGoal.maintain
                  ? goal.range(centre).lower
                  : centre;
              if (lowestTarget < minWeight) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.l10n.target_weight_warning),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 10),
                  ),
                );
              } else if (notifier.userTargetWeight == null ||
                  currentSliderValue != initialSliderValue ||
                  goal != notifier.weightGoal) {
                // Only a changed goal restarts it, and with it "since goal".
                notifier.userTargetWeight = centre;
                notifier.weightGoal = goal;
                notifier.userTargetWeightSetDate = DateTime.now();
              }
              // force rebuilding linechart and widgets
              MeasurementDatabase().fireStream();
              Navigator.pop(context, true);
            }),
          );
        },
      ) ??
      false;
  return accepted;
}

List<Widget> _actions(BuildContext context, VoidCallback onSave) => <Widget>[
  QPDialogAction(
    onPressed: () => Navigator.pop(context, false),
    icon: PhosphorIconsRegular.x,
    label: context.l10n.abort,
  ),
  QPDialogAction(
    onPressed: onSave,
    icon: PhosphorIconsFill.floppyDiskBack,
    label: context.l10n.save,
    isPrimary: true,
  ),
];
