import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/pages/goal_setup_page.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/first_run/question_layout.dart';

/// Asks for a goal, which a page of its own then sets.
class GoalQuestion extends StatelessWidget {
  /// Creates the question.
  const GoalQuestion({required this.onAnswered, super.key});

  /// Called once there is a goal, or none is wanted.
  final VoidCallback onAnswered;

  Future<void> _choose(BuildContext context, WeightGoal goal) async {
    final bool? isSaved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => GoalSetupPage(isNew: true, firstGoal: goal),
      ),
    );
    if (isSaved ?? false) {
      onAnswered();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<Widget> answers = <Widget>[
      _Answer(
        icon: PhosphorIconsRegular.trendDown,
        text: l10n.loseWeightChoice,
        onTap: () => _choose(context, WeightGoal.lose),
      ),
      _Answer(
        icon: PhosphorIconsRegular.arrowsInLineVertical,
        text: l10n.holdWeightChoice,
        onTap: () => _choose(context, WeightGoal.maintain),
      ),
      _Answer(
        icon: PhosphorIconsRegular.trendUp,
        text: l10n.gainWeightChoice,
        onTap: () => _choose(context, WeightGoal.gain),
      ),
      _Answer(
        icon: PhosphorIconsRegular.chartLine,
        text: l10n.justKeepTrack,
        onTap: onAnswered,
      ),
    ];
    return QuestionLayout(
      question: l10n.firstRunGoal,
      hint: l10n.firstRunGoalHint,
      children: <Widget>[
        for (final (int index, Widget answer) in answers.indexed) ...<Widget>[
          if (index > 0)
            const Divider(
              indent: AppLayout.spaceLg,
              endIndent: AppLayout.spaceLg,
            ),
          answer,
        ],
      ],
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer({required this.icon, required this.text, required this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppLayout.spaceLg),
          child: Row(
            spacing: AppLayout.spaceMd,
            children: <Widget>[
              Icon(icon, size: AppLayout.iconSize, color: color),
              Expanded(
                child: Text(
                  text,
                  style: theme.textTheme.sentence.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                PhosphorIconsRegular.caretRight,
                size: AppLayout.chevronSize,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
