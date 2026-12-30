import 'dart:convert';

import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/body_database.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/preferences.dart';

/// A backup in a format this version of the app does not know.
class UnknownBackupFormat extends FormatException {
  /// Creates the exception for the [version] in the file.
  const UnknownBackupFormat(Object? version)
    : super('Unknown backup version: $version');
}

/// A backup file: the settings and all entries of one user.
class Backup {
  /// Backup of everything that is stored and of the settings that differ from
  /// their defaults.
  factory Backup.current() {
    final Preferences prefs = Preferences();
    return Backup._(
      measurements: MeasurementDatabase().measurements,
      body: BodyDatabase().records,
      milestones: MilestoneDatabase().records,
      settings: prefs.exportSettings(prefs.backupSettings),
      userSettings: prefs.exportSettings(prefs.userBackupSettings),
    );
  }

  /// Parses a backup written by [toJsonString] or by trale.
  ///
  /// Throws an [UnknownBackupFormat] for another version, and any other
  /// [FormatException] if the content is no backup, does not hold exactly one
  /// user or has an invalid entry.
  factory Backup.parse(String content) {
    final Object? backup = jsonDecode(content);
    if (backup is! Map<String, dynamic> ||
        (backup['app'] != backupFormat.app &&
            backup['app'] != traleBackupFormat.app)) {
      throw const FormatException('Not a backup');
    }
    final bool isOwn =
        backup['app'] == backupFormat.app &&
        backup['version'] == backupFormat.version;
    if (!isOwn &&
        (backup['app'] != traleBackupFormat.app ||
            backup['version'] != traleBackupFormat.version)) {
      throw UnknownBackupFormat(backup['version']);
    }
    if (backup case {'users': <Object?>[final Map<String, dynamic> user]}) {
      return Backup._(
        measurements: _records(user, 'measurements', Measurement.fromJson),
        body: isOwn
            ? _records(user, 'body_measurements', BodyMeasurement.fromJson)
            : const <BodyMeasurement>[],
        milestones: isOwn
            ? _records(user, 'milestones', Milestone.fromJson)
            : const <Milestone>[],
        settings: _settings(backup),
        userSettings: _settings(user),
        isOwn: isOwn,
      );
    }
    throw const FormatException('Backup must hold exactly one user');
  }

  Backup._({
    required this.measurements,
    required this.body,
    required this.milestones,
    this.settings,
    this.userSettings,
    this.isOwn = true,
  });

  static List<T> _records<T>(
    Map<String, dynamic> user,
    String key,
    T Function(Map<String, dynamic> json) parse,
  ) => switch (user[key]) {
    final List<dynamic> entries => <T>[
      for (final Object? entry in entries)
        if (entry is Map<String, dynamic>)
          parse(entry)
        else
          throw FormatException('Invalid entry of $key in backup: $entry'),
    ],
    _ => throw FormatException('Backup without $key'),
  };

  /// Measurements of the user.
  final List<Measurement> measurements;

  /// Body measurements of the user.
  final List<BodyMeasurement> body;

  /// Milestones the user has reached.
  final List<Milestone> milestones;

  /// App-wide settings that differ from their defaults, null if not included.
  final Map<String, Object?>? settings;

  /// Settings of the user that differ from their defaults, null if not
  /// included.
  final Map<String, Object?>? userSettings;

  /// Whether the backup is in the format of this app and not that of trale.
  final bool isOwn;

  /// Settings that backups in the format of trale know nothing about.
  static const Set<String> _ownSettings = <String>{
    'milestoneStep',
    'trackedParts',
  };

  /// Whether the backup includes settings.
  bool get hasSettings => settings != null || userSettings != null;

  /// Stores the included settings, resetting the ones the backup leaves out.
  ///
  /// Skips a setting this version does not know or cannot read, and leaves
  /// alone what the format of the backup has no place for.
  Future<void> restoreSettings() async {
    final Preferences prefs = Preferences();
    if (settings case final Map<String, Object?> values) {
      await _restore(prefs.backupSettings, values);
    }
    if (userSettings case final Map<String, Object?> values) {
      await _restore(
        <String, QPBackupSetting<Object>>{
          ...prefs.userBackupSettings,
        }..removeWhere((String key, _) => !isOwn && _ownSettings.contains(key)),
        values,
      );
    }
  }

  /// JSON written elsewhere can hold a decimal as a whole number.
  static Future<void> _restore(
    Map<String, QPBackupSetting<Object>> settings,
    Map<String, Object?> values,
  ) => Preferences().restoreSettings(settings, <String, Object?>{
    for (final MapEntry<String, Object?>(:String key, :Object? value)
        in values.entries)
      key: value is int && settings[key] is QPBackupSetting<double>
          ? value.toDouble()
          : value,
  });

  static Map<String, Object?>? _settings(Map<String, dynamic> json) =>
      switch (json['settings']) {
        final Map<String, dynamic> settings => settings,
        _ => null,
      };

  /// Backup file content as JSON.
  String toJsonString() =>
      const JsonEncoder.withIndent('  ').convert(<String, Object>{
        'app': backupFormat.app,
        'version': backupFormat.version,
        'settings': ?settings,
        'users': <Map<String, Object>>[
          <String, Object>{
            'settings': ?userSettings,
            'measurements': <Map<String, Object>>[
              for (final Measurement m in measurements) m.toJson(),
            ],
            'body_measurements': <Map<String, Object>>[
              for (final BodyMeasurement record in body) record.toJson(),
            ],
            'milestones': <Map<String, Object>>[
              for (final Milestone milestone in milestones) milestone.toJson(),
            ],
          },
        ],
      });
}
