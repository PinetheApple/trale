import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart'
    show QPReminderStateExtension;
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/settings_export.dart';
import 'package:trale/pages/settings_reminder.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/today/today_rows.dart';

/// What to set up next, below the first entries.
class FirstSteps extends StatelessWidget {
  /// Creates the rows; a goal needs an entry, see [offersGoal].
  const FirstSteps({required this.offersGoal, super.key});

  /// Whether to offer setting a goal.
  final bool offersGoal;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final AppLocalizations l10n = context.l10n;
    return RowGroup(
      children: <Widget>[
        if (offersGoal && notifier.effectiveTargetWeight == null)
          AppListRow(
            icon: PhosphorIconsRegular.flag,
            title: l10n.setGoal,
            subtitle: l10n.setGoalHint,
            onTap: () => openProfile(context),
            showChevron: true,
          ),
        if (!notifier.reminderEnabled)
          AppListRow(
            icon: PhosphorIconsRegular.bell,
            title: l10n.setReminder,
            subtitle: l10n.setReminderHint,
            onTap: () => _open(context, const ReminderSettingsPage()),
            showChevron: true,
          ),
        AppListRow(
          icon: PhosphorIconsRegular.downloadSimple,
          title: l10n.bringData,
          subtitle: l10n.bringDataHint,
          onTap: () => _open(context, const ExportSettingsPage()),
          showChevron: true,
        ),
      ],
    );
  }

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}
