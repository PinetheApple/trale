import 'dart:convert';

import 'package:quantumphysique/quantumphysique.dart'
    show QPReminderStateExtension;
import 'package:trale/core/app_texts.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/iso_day.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/weight_texts.dart';

/// When to remind to weigh in, and all the notification can say, as JSON.
///
/// The native side works out the times from it, so reminders go on after a
/// pause and skip a day with an entry without the app being opened.
String reminderPlan(
  TraleNotifier notifier,
  AppTexts texts, {
  required DateTime today,
}) {
  final AppLocalizations l10n = texts.l10n;
  final Measurement? last =
      MeasurementDatabase().sortedMeasurements.firstOrNull?.measurement;
  return jsonEncode(<String, Object?>{
    'isEnabled': notifier.reminderEnabled,
    'days': notifier.reminderDays,
    'hour': notifier.reminderHour,
    'minute': notifier.reminderMinute,
    'pausedUntil': switch (notifier.remindersPausedUntil) {
      final DateTime day => isoDay(day),
      null => null,
    },
    'loggedDay': last != null && daysBetween(last.date, today) == 0
        ? isoDay(today)
        : null,
    'logsHere': notifier.logsFromReminder,
    'hidesNumbers': notifier.hidesNumbersWhenLocked,
    'title': l10n.reminderNotificationTitle,
    'body': last == null || notifier.trendOnly
        ? l10n.reminderNotificationBody
        : l10n.lastTime(weight: notifier.weightText(last.weight)),
    'plainBody': l10n.reminderNotificationBody,
    'hidden': l10n.hiddenReminder,
    'log': l10n.logWeight,
    'snooze': l10n.inAnHour,
    'hint': l10n.weightInUnit(unit: notifier.unit.name),
    'channel': l10n.weightReminderChannel,
    'channelDescription': l10n.weightReminderChannelHint,
  });
}
