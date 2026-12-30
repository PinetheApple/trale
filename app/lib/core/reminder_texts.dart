import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/reminders.dart';

/// Arms the reminders as the settings say, in the language of [l10n].
Future<void> applyReminders(AppLocalizations l10n) async {
  await rescheduleWeightReminders(
    title: l10n.reminderNotificationTitle,
    body: l10n.reminderNotificationBody,
  );
  await _armMeasureReminders(l10n);
}

/// Counts the reminders to measure from the last measurement again.
Future<void> updateMeasureReminders(AppLocalizations l10n) async {
  if (Preferences().measureReminderWeeks > 0) {
    await _armMeasureReminders(l10n);
  }
}

Future<void> _armMeasureReminders(AppLocalizations l10n) =>
    rescheduleMeasureReminders(
      title: l10n.measureNotificationTitle,
      body: l10n.measureNotificationBody,
    );
