part of '../trale_notifier.dart';

/// Extension on [TraleNotifier] holding the pause of the reminders and the one
/// to measure; the rest of their state is in [QPReminderStateExtension].
extension ReminderPauseExtension on TraleNotifier {
  /// The day reminders start again, null while they are not paused.
  DateTime? get remindersPausedUntil {
    final DateTime? day = _prefs.remindersPausedUntil;
    return day != null && day.isAfter(DateTime.now()) ? day : null;
  }

  /// Pauses the reminders until [day], or ends the pause.
  set remindersPausedUntil(DateTime? day) {
    _prefs.remindersPausedUntil = day;
    notify;
  }

  /// Whether a weight can be typed in the reminder itself.
  bool get logsFromReminder => _prefs.logsFromReminder;

  /// Sets whether a weight can be typed in the reminder itself.
  set logsFromReminder(bool value) {
    if (value != logsFromReminder) {
      _prefs.logsFromReminder = value;
      notify;
    }
  }

  /// Whether the reminder shows no numbers on the lock screen.
  bool get hidesNumbersWhenLocked => _prefs.hidesNumbersWhenLocked;

  /// Sets whether the reminder shows no numbers on the lock screen.
  set hidesNumbersWhenLocked(bool value) {
    if (value != hidesNumbersWhenLocked) {
      _prefs.hidesNumbersWhenLocked = value;
      notify;
    }
  }

  /// Weeks from one reminder to measure to the next, 0 without any.
  int get measureReminderWeeks => _prefs.measureReminderWeeks;

  /// Sets the weeks, counted from today if there was no reminder before.
  set measureReminderWeeks(int weeks) {
    if (weeks == measureReminderWeeks) {
      return;
    }
    if (weeks == 0 || measureReminderWeeks == 0) {
      _prefs.measureReminderSince = weeks == 0 ? null : DateTime.now();
    }
    _prefs.measureReminderWeeks = weeks;
    notify;
  }
}
