part of '../preferences.dart';

/// Extension grouping reminder_prefs settings on [Preferences].
///
/// [reminderEnabled], [reminderDays], [reminderHour], [reminderMinute] are now
/// owned by [QPReminderPrefsExtension] on [QPPreferences].
extension ReminderPrefsExtension on Preferences {
  /// Get stats range
  StatsRange get statsRange => prefs.getString('statsRange')!.toStatsRange()!;

  /// Set stats range
  set statsRange(StatsRange range) => prefs.setString('statsRange', range.name);

  /// The day reminders start again, null while they are not paused.
  DateTime? get remindersPausedUntil =>
      DateTime.tryParse(prefs.getString('remindersPausedUntil')!);

  /// Sets the day reminders start again.
  set remindersPausedUntil(DateTime? day) =>
      prefs.setString('remindersPausedUntil', day?.toIso8601String() ?? '');

  /// Weeks from one reminder to measure to the next, 0 without any.
  int get measureReminderWeeks => prefs.getInt('measureReminderWeeks')!;

  /// Sets the weeks from one reminder to measure to the next.
  set measureReminderWeeks(int weeks) =>
      prefs.setInt('measureReminderWeeks', weeks);

  /// The day the reminder to measure was turned on, null while it is off.
  DateTime? get measureReminderSince =>
      DateTime.tryParse(prefs.getString('measureReminderSince')!);

  /// Sets the day the reminder to measure was turned on.
  set measureReminderSince(DateTime? day) =>
      prefs.setString('measureReminderSince', day?.toIso8601String() ?? '');

  /// Whether a weight can be typed in the reminder itself.
  bool get logsFromReminder => prefs.getBool('logsFromReminder')!;

  /// Sets whether a weight can be typed in the reminder itself.
  set logsFromReminder(bool value) => prefs.setBool('logsFromReminder', value);

  /// Whether the reminder shows no numbers on the lock screen.
  bool get hidesNumbersWhenLocked => prefs.getBool('hidesNumbersWhenLocked')!;

  /// Sets whether the reminder shows no numbers on the lock screen.
  set hidesNumbersWhenLocked(bool value) =>
      prefs.setBool('hidesNumbersWhenLocked', value);

  /// Whether the reminder ids of pre-registry builds have been cancelled.
  bool get legacyReminderIdsCleared =>
      prefs.getBool('legacyReminderIdsCleared') ?? false;

  /// Records that the reminder ids of pre-registry builds are gone.
  set legacyReminderIdsCleared(bool value) =>
      prefs.setBool('legacyReminderIdsCleared', value);
}
