import 'package:hive_ce/hive.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPAppLogger;
import 'package:shared_preferences/shared_preferences.dart';

/// Runs [change] on several [boxes], and on [settings] if it writes some too;
/// false, with all of them as they were, if it throws.
Future<bool> changeTogether(
  List<Box<dynamic>> boxes,
  Future<void> Function() change, {
  SharedPreferences? settings,
}) async {
  final List<Map<dynamic, dynamic>> before = <Map<dynamic, dynamic>>[];
  final Map<String, Object?> settingsBefore = <String, Object?>{
    for (final String key in settings?.getKeys() ?? const <String>{})
      key: settings!.get(key),
  };
  try {
    for (final Box<dynamic> box in boxes) {
      before.add(box.toMap());
    }
    await change();
    return true;
  } catch (e) {
    QPAppLogger.error('Failed to change the data', tag: 'Store', error: e);
  }
  for (final (int index, Map<dynamic, dynamic> entries) in before.indexed) {
    await _tryBack(() => _restoreBox(boxes[index], entries));
  }
  if (settings != null) {
    await _tryBack(() => _restoreSettings(settings, settingsBefore));
  }
  return false;
}

/// Goes on with the rest if one of them cannot go back.
Future<void> _tryBack(Future<void> Function() restore) async {
  try {
    await restore();
  } catch (e) {
    QPAppLogger.error('Failed to go back', tag: 'Store', error: e);
  }
}

Future<void> _restoreBox(
  Box<dynamic> box,
  Map<dynamic, dynamic> entries,
) async {
  await box.deleteAll(<dynamic>[
    for (final dynamic key in box.keys)
      if (!entries.containsKey(key)) key,
  ]);
  await box.putAll(entries);
}

Future<void> _restoreSettings(
  SharedPreferences settings,
  Map<String, Object?> before,
) async {
  for (final String key in settings.getKeys()) {
    if (!before.containsKey(key)) {
      await settings.remove(key);
    }
  }
  for (final MapEntry<String, Object?>(:String key, :Object? value)
      in before.entries) {
    await switch (value) {
      final String value => settings.setString(key, value),
      final bool value => settings.setBool(key, value),
      final int value => settings.setInt(key, value),
      final double value => settings.setDouble(key, value),
      final List<String> value => settings.setStringList(key, value),
      _ => throw ArgumentError.value(value, key, 'No preference type'),
    };
  }
}
