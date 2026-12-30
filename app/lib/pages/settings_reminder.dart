import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart'
    show QPReminderStateExtension;
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/reminder_texts.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/settings/allow_notifications.dart';
import 'package:trale/widget/settings/day_boxes.dart';

/// Settings of the reminders to weigh in and to measure.
class ReminderSettingsPage extends StatelessWidget {
  /// Creates the page.
  const ReminderSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final int weeks = notifier.measureReminderWeeks;
    final bool hasReminder = notifier.reminderEnabled || weeks > 0;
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
        ],
        RowGroup(
          children: <Widget>[
            if (hasReminder)
              AppListRow(
                title: l10n.time,
                value: notifier.reminderTime.format(context),
                onTap: () => _chooseTime(context),
                showChevron: true,
              ),
            AppListRow(
              title: l10n.remindMeToMeasure,
              subtitle: weeks == 0 ? null : l10n.measureReminderHint,
              value: _intervalName(l10n, weeks),
              onTap: () => _chooseInterval(context),
              showChevron: true,
            ),
            if (hasReminder) _pauseRow(context, notifier),
          ],
        ),
        if (notifier.reminderEnabled)
          RowGroup(
            title: l10n.inTheNotification,
            children: <Widget>[
              SwitchRow(
                title: l10n.logFromReminder,
                value: notifier.logsFromReminder,
                onChanged: (bool value) => notifier.logsFromReminder = value,
              ),
              SwitchRow(
                title: l10n.hideNumbersWhenLocked,
                value: notifier.hidesNumbersWhenLocked,
                onChanged: (bool value) =>
                    notifier.hidesNumbersWhenLocked = value,
              ),
            ],
          ),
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
      if (!await allowNotifications(context)) {
        return;
      }
      if (notifier.reminderDays.isEmpty) {
        notifier.reminderDays = <int>[
          for (int day = DateTime.monday; day <= DateTime.sunday; day++) day,
        ];
      }
    }
    notifier.reminderEnabled = value;
    await (value ? armReminders(l10n) : applyReminders(l10n));
  }

  /// Weeks between two reminders to measure to choose from: none is closer
  /// than two, as a body changes slowly.
  static const List<int> _intervals = <int>[0, 2, 4, 8, 12];

  String _intervalName(AppLocalizations l10n, int weeks) =>
      weeks == 0 ? l10n.valueOff : l10n.everyWeeks(count: weeks);

  Future<void> _chooseInterval(BuildContext context) async {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    final int? weeks = await showChoiceSheet<int>(
      context,
      title: l10n.remindMeToMeasure,
      options: _intervals,
      selected: notifier.measureReminderWeeks,
      labelOf: (int weeks) => _intervalName(l10n, weeks),
    );
    if (weeks == null ||
        !context.mounted ||
        (weeks > 0 && !await allowNotifications(context))) {
      return;
    }
    notifier.measureReminderWeeks = weeks;
    await (weeks > 0 ? armReminders(l10n) : applyReminders(l10n));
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
