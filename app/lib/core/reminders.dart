import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';

import 'package:trale/core/body_database.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/widget/log/log_overlay.dart';
import 'package:trale/widget/log/log_sheet.dart';

/// Named route that opens the log sheet with the measurements.
const String logMeasurementsRoute = '/logMeasurements';

/// Tag every reminder to measure is registered under.
const String measureReminderTag = 'measure';

/// Id of the channel the reminders to measure are posted on.
const String measureReminderChannelId = 'trale_measure_reminder';

/// Arms the next reminders to measure from the stored settings, counted from
/// the last measurement.
///
/// A reminder repeats weekly at most, so single ones stand in for the series
/// until the app opens again.
Future<void> rescheduleMeasureReminders({
  required String title,
  required String body,
  required QPNotificationChannel channel,
}) async {
  final Preferences prefs = Preferences();
  await prefs.loaded;
  final DateTime? since = prefs.measureReminderSince;
  final DateTime? last = BodyDatabase().records.firstOrNull?.day;
  final DateTime now = DateTime.now();
  final DateTime? pausedUntil = prefs.remindersPausedUntil;
  await QPReminderRegistry().rearm(measureReminderTag, <QPReminderRequest>[
    if (prefs.measureReminderWeeks > 0 && since != null)
      for (final (int index, DateTime at) in measureReminderTimes(
        last: last == null || daysBetween(since, last) < 0 ? since : last,
        weeks: prefs.measureReminderWeeks,
        time: TimeOfDay(hour: prefs.reminderHour, minute: prefs.reminderMinute),
        now: now,
        pausedUntil: pausedUntil,
      ).indexed)
        QPReminderRequest(
          tag: '$measureReminderTag:$index',
          title: title,
          body: body,
          scheduledFor: at,
          channel: channel,
          repeat: QPReminderRepeat.once,
          route: logMeasurementsRoute,
        ),
  ]);
}

/// Reminders to measure armed ahead.
const int _measureRemindersAhead = 4;

/// When to remind next: every so many [weeks] after the day of [last], and
/// once a pause ends if one of these falls into it.
List<DateTime> measureReminderTimes({
  required DateTime last,
  required int weeks,
  required TimeOfDay time,
  required DateTime now,
  DateTime? pausedUntil,
}) {
  DateTime at(DateTime day, int weeksLater) => DateTime(
    day.year,
    day.month,
    day.day + weeksLater * DateTime.daysPerWeek,
    time.hour,
    time.minute,
  );
  int next = weeks;
  while (!at(last, next).isAfter(now)) {
    next += weeks;
  }
  final DateTime first = at(last, next);
  final DateTime start = pausedUntil != null && pausedUntil.isAfter(first)
      ? at(pausedUntil, 0)
      : first;
  return <DateTime>[
    for (int i = 0; i < _measureRemindersAhead; i++) at(start, i * weeks),
  ];
}

/// Cancels the weekly reminders to weigh in that earlier versions armed, which
/// would keep firing next to those of the native side.
///
/// Before the reminder registry existed, they had ids it knows nothing about:
/// 1000 plus the ISO weekday. Those are cancelled by number, once.
Future<void> cancelFormerWeightReminders() async {
  final Preferences prefs = Preferences();
  await prefs.loaded;
  await QPReminderRegistry().cancelTag('weight');
  if (prefs.legacyReminderIdsCleared) {
    return;
  }
  for (int day = DateTime.monday; day <= DateTime.sunday; day++) {
    await QPNotificationService().cancel(1000 + day);
  }
  prefs.legacyReminderIdsCleared = true;
}

/// Serves the route a tapped reminder to measure opens.
///
/// It is transparent so the sheet appears over the screen the user was last on
/// instead of over a blank page.
Route<void>? buildReminderRoute(RouteSettings settings) {
  if (settings.name != logMeasurementsRoute) {
    return null;
  }
  return PageRouteBuilder<void>(
    settings: settings,
    opaque: false,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
        ) => const LogOverlay(side: LogSide.measurements),
  );
}
