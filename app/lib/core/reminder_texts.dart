import 'package:quantumphysique/quantumphysique.dart'
    show QPNotificationChannel;
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/reminders.dart';

/// Arms the reminders to measure as the settings say, in the language of
/// [l10n]; those to weigh in follow the settings on their own.
Future<void> applyReminders(AppLocalizations l10n) async {
  await cancelFormerWeightReminders();
  await rescheduleMeasureReminders(
    title: l10n.measureNotificationTitle,
    body: l10n.measureNotificationBody,
    channel: QPNotificationChannel(
      id: measureReminderChannelId,
      name: l10n.measureReminderChannel,
      description: l10n.measureReminderChannelHint,
    ),
  );
}

/// Counts the reminders to measure from the last measurement again.
Future<void> updateMeasureReminders(AppLocalizations l10n) async {
  if (Preferences().measureReminderWeeks > 0) {
    await applyReminders(l10n);
  }
}
