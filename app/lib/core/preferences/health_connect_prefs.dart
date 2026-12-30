part of '../preferences.dart';

/// Extension grouping health connect settings on [Preferences].
extension HealthConnectPrefsExtension on Preferences {
  /// get healthConnectEnabled
  bool get healthConnectEnabled =>
      prefs.getBool('healthConnectEnabled') ?? false;

  /// set healthConnectEnabled
  set healthConnectEnabled(bool enabled) =>
      prefs.setBool('healthConnectEnabled', enabled);

  /// When weights last went in or out, null before the first time.
  DateTime? get healthConnectSyncedAt =>
      DateTime.tryParse(prefs.getString('healthConnectSyncedAt')!);

  /// Sets when weights last went in or out.
  set healthConnectSyncedAt(DateTime? date) =>
      prefs.setString('healthConnectSyncedAt', date?.toIso8601String() ?? '');

  /// get healthConnectImportEnabled
  bool get healthConnectImportEnabled =>
      prefs.getBool('healthConnectImportEnabled') ?? false;

  /// set healthConnectImportEnabled
  set healthConnectImportEnabled(bool enabled) =>
      prefs.setBool('healthConnectImportEnabled', enabled);

  /// get healthConnectExportEnabled
  bool get healthConnectExportEnabled =>
      prefs.getBool('healthConnectExportEnabled') ?? false;

  /// set healthConnectExportEnabled
  set healthConnectExportEnabled(bool enabled) =>
      prefs.setBool('healthConnectExportEnabled', enabled);
}
