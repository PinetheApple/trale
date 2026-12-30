import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';

import 'package:trale/core/body_database.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/widget/log/log_overlay.dart';
import 'package:trale/widget/log/log_sheet.dart';

/// Named route that opens the log sheet over the running app.
const String addWeightRoute = '/addWeight';

/// Tag every weight-logging reminder is registered under.
///
/// The reminder of a single weekday is tagged `weight:<ISO weekday>`, so the
/// tag below addresses all seven of them at once.
const String weightReminderTag = 'weight';

/// Channel the weight reminders are posted on.
const QPNotificationChannel weightReminderChannel = QPNotificationChannel(
  id: 'trale_weight_reminder',
  name: 'Weight reminder',
  description: 'Reminders to log your weight',
);

/// Named route that opens the log sheet with the measurements.
const String logMeasurementsRoute = '/logMeasurements';

/// Tag every reminder to measure is registered under.
const String measureReminderTag = 'measure';

/// Channel the reminders to measure are posted on.
const QPNotificationChannel measureReminderChannel = QPNotificationChannel(
  id: 'trale_measure_reminder',
  name: 'Measurement reminder',
  description: 'Reminders to measure your body',
);

/// Arms the next reminders to measure from the stored settings, counted from
/// the last measurement.
///
/// A reminder repeats weekly at most, so single ones stand in for the series
/// until the app opens again.
Future<void> rescheduleMeasureReminders({
  required String title,
  required String body,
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
          channel: measureReminderChannel,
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

/// Re-arms the weekly weight reminders from the stored settings.
///
/// Called on every app start — see [QPReminderRegistry.rearm] for why.
Future<void> rescheduleWeightReminders({
  required String title,
  required String body,
}) async {
  final Preferences prefs = Preferences();
  await prefs.loaded;

  await _cancelPreRegistryReminders(prefs);
  final DateTime now = DateTime.now();
  final DateTime? pausedUntil = prefs.remindersPausedUntil;
  final bool isPaused = pausedUntil != null && pausedUntil.isAfter(now);
  await QPReminderRegistry().rearm(weightReminderTag, <QPReminderRequest>[
    if (prefs.reminderEnabled)
      for (final int day in prefs.reminderDays)
        for (int week = 0; week < (isPaused ? _weeksAfterPause : 1); week++)
          QPReminderRequest(
            tag: '$weightReminderTag:$day',
            title: title,
            body: body,
            scheduledFor: _occurrence(
              prefs,
              day,
              from: isPaused ? pausedUntil : now,
              week: week,
            ),
            channel: weightReminderChannel,
            repeat: isPaused ? QPReminderRepeat.once : QPReminderRepeat.weekly,
            route: addWeightRoute,
          ),
  ]);

  await skipTodaysWeightReminder();
}

/// Weeks of reminders armed for after a pause.
///
/// Android starts a weekly alarm at once, so until the app opens again and
/// arms the series, single reminders stand in for it.
const int _weeksAfterPause = 4;

/// The reminder of [weekday] in the given [week] after [from].
DateTime _occurrence(
  Preferences prefs,
  int weekday, {
  required DateTime from,
  required int week,
}) {
  final DateTime first = QPNotificationService.nextWeekdayInstance(
    weekday,
    prefs.reminderHour,
    prefs.reminderMinute,
    from: from,
  );
  return DateTime(
    first.year,
    first.month,
    first.day + week * DateTime.daysPerWeek,
    first.hour,
    first.minute,
  );
}

/// Cancels the ids the weekly reminders were armed under before the reminder
/// registry existed: 1000 plus the ISO weekday.
///
/// Android re-arms a weekly notification on its own, so an alarm left behind
/// by an older build keeps firing next to its replacement forever. The
/// registry knows nothing about those ids, so they are cancelled by number,
/// once, on the first start after the update.
Future<void> _cancelPreRegistryReminders(Preferences prefs) async {
  if (prefs.legacyReminderIdsCleared) {
    return;
  }
  for (int day = DateTime.monday; day <= DateTime.sunday; day++) {
    await QPNotificationService().cancel(1000 + day);
  }
  prefs.legacyReminderIdsCleared = true;
}

/// Drops today's weight reminder once a measurement for today exists.
///
/// The weekly series keeps running; only this week's occurrence is skipped.
Future<void> skipTodaysWeightReminder() async {
  final DateTime today = DateTime.now();
  if (dayInMeasurements(today, MeasurementDatabase().measurements)) {
    await QPReminderRegistry().skipOn(weightReminderTag, today);
  }
}

/// Serves the routes a tapped reminder opens.
///
/// They are transparent so the sheet appears over the screen the user was last
/// on instead of over a blank page.
Route<void>? buildReminderRoute(RouteSettings settings) {
  final LogSide? side = switch (settings.name) {
    addWeightRoute => LogSide.weight,
    logMeasurementsRoute => LogSide.measurements,
    _ => null,
  };
  if (side == null) {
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
        ) => LogOverlay(side: side),
  );
}
