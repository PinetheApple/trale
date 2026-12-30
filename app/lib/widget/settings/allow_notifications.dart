import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart'
    show QPNotificationService;
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/reminder_texts.dart';
import 'package:trale/widget/app_message.dart';

/// Asks to be allowed to notify, and says so if that is refused.
Future<bool> allowNotifications(BuildContext context) async {
  final bool isAllowed = await QPNotificationService().requestPermission();
  if (!isAllowed && context.mounted) {
    showAppMessage(context, text: context.l10n.reminderNotAllowed);
  }
  return isAllowed;
}

/// Arms the reminders, then asks to be allowed to remind to the minute.
///
/// In this order, as that question leaves the app and may be its end.
Future<void> armReminders(AppLocalizations l10n) async {
  await applyReminders(l10n);
  await QPNotificationService().requestExactAlarmPermission();
  await applyReminders(l10n);
}
