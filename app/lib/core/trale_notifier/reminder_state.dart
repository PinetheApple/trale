part of '../trale_notifier.dart';

/// Extension on [TraleNotifier] holding the pause of the reminders; the rest
/// of their state is in [QPReminderStateExtension].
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
}
