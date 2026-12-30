import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/weight_texts.dart';

/// Says why a target is too low to be saved.
class TargetLimit extends StatelessWidget {
  /// Creates the text for [goal], whose lowest target is [lowest] kg.
  const TargetLimit({required this.goal, required this.lowest, super.key});

  /// What the user wants to do.
  final WeightGoal goal;

  /// The lowest target in kg.
  final double lowest;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final String weight = notifier.weightText(lowest);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.spaceLg,
        vertical: AppLayout.spaceSm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppLayout.innerRadius,
        children: <Widget>[
          Icon(
            PhosphorIconsRegular.info,
            size: AppLayout.iconSize,
            color: Theme.of(context).colorScheme.error,
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                goal == WeightGoal.maintain
                    ? l10n.holdLimit(weight: weight)
                    : notifier.userHeight == null
                    ? l10n.targetLimitNoHeight(weight: weight)
                    : l10n.targetLimit(weight: weight),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
