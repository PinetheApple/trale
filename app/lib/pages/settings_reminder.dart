import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart'
    show QPNotificationService, QPReminderStateExtension;
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/reminders.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_message.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/settings/day_boxes.dart';

/// Arms the reminders as the settings say, in the language of [l10n].
Future<void> applyReminders(AppLocalizations l10n) => rescheduleWeightReminders(
  title: l10n.reminderNotificationTitle,
  body: l10n.reminderNotificationBody,
);

/// Settings of the reminders to log a weight.
class ReminderSettingsPage extends StatelessWidget {
  /// Creates the page.
  const ReminderSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return AppPage(
      title: l10n.reminders,
      children: <Widget>[
        SwitchRow(
          title: l10n.remindMeToWeighIn,
          value: notifier.reminderEnabled,
          onChanged: (bool value) => _setEnabled(context, value: value),
        ),
        if (notifier.reminderEnabled) ...<Widget>[
          GroupTitle(l10n.reminderDaysTitle),
          DayBoxes(
            selected: notifier.reminderDays,
            onChanged: (List<int> days) {
              notifier.reminderDays = days;
              applyReminders(l10n);
            },
          ),
          if (notifier.reminderDays.isEmpty) GroupNote(l10n.reminderNoDays),
          const SizedBox(height: AppLayout.spaceSm),
          RowGroup(
            children: <Widget>[
              AppListRow(
                title: l10n.time,
                value: notifier.reminderTime.format(context),
                onTap: () => _chooseTime(context),
                showChevron: true,
              ),
              _pauseRow(context, notifier),
            ],
          ),
        ],
        GroupNote(l10n.reminderOnlyWithoutEntry),
      ],
    );
  }

  Future<void> _setEnabled(BuildContext context, {required bool value}) async {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    if (value) {
      final QPNotificationService service = QPNotificationService();
      if (!await service.requestPermission()) {
        if (context.mounted) {
          showAppMessage(context, text: l10n.reminderNotAllowed);
        }
        return;
      }
      await service.requestExactAlarmPermission();
      if (notifier.reminderDays.isEmpty) {
        notifier.reminderDays = <int>[
          for (int day = DateTime.monday; day <= DateTime.sunday; day++) day,
        ];
      }
    }
    notifier.reminderEnabled = value;
    await applyReminders(l10n);
  }

  Future<void> _chooseTime(BuildContext context) async {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: notifier.reminderTime,
    );
    if (time != null) {
      notifier.reminderTime = time;
      await applyReminders(l10n);
    }
  }

  Widget _pauseRow(BuildContext context, TraleNotifier notifier) {
    final AppLocalizations l10n = context.l10n;
    final DateTime? until = notifier.remindersPausedUntil;
    return AppListRow(
      title: l10n.pauseReminders,
      subtitle: until == null
          ? l10n.pauseRemindersHint
          : l10n.pausedUntil(day: DateWords.of(context).day(until)),
      onTap: () => showAppSheet<void>(
        context: context,
        builder: (_) => const _PauseSheet(),
      ),
      showChevron: true,
    );
  }
}

/// Chooses how long reminders pause, or ends the pause.
class _PauseSheet extends StatelessWidget {
  const _PauseSheet();

  /// Lengths of a pause to choose from.
  static const List<int> _weeks = <int>[1, 2, 4];

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DateWords words = DateWords.of(context);
    return AppSheet(
      title: l10n.pauseReminders,
      child: RowGroup(
        children: <Widget>[
          for (final int weeks in _weeks)
            if (dayAfter(words.today, weeks * DateTime.daysPerWeek)
                case final DateTime day)
              RadioRow(
                title: l10n.pauseWeeks(count: weeks, day: words.day(day)),
                isSelected: day == notifier.remindersPausedUntil,
                onTap: () => _pause(context, day),
              ),
          if (notifier.remindersPausedUntil != null)
            AppListRow(
              title: l10n.endPause,
              onTap: () => _pause(context, null),
            ),
        ],
      ),
    );
  }

  void _pause(BuildContext context, DateTime? until) {
    Provider.of<TraleNotifier>(context, listen: false).remindersPausedUntil =
        until;
    applyReminders(context.l10n);
    Navigator.of(context).pop();
  }
}
