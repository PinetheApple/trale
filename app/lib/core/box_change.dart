import 'package:hive_ce/hive.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPAppLogger;

/// Runs [change] on several [boxes]; false, with all of them as they were, if
/// it throws.
Future<bool> changeTogether(
  List<Box<dynamic>> boxes,
  Future<void> Function() change,
) async {
  final List<Map<dynamic, dynamic>> before = <Map<dynamic, dynamic>>[];
  try {
    for (final Box<dynamic> box in boxes) {
      before.add(box.toMap());
    }
    await change();
    return true;
  } catch (e) {
    QPAppLogger.error('Failed to change the boxes', tag: 'Store', error: e);
  }
  for (final (int index, Map<dynamic, dynamic> entries) in before.indexed) {
    try {
      await boxes[index].deleteAll(<dynamic>[
        for (final dynamic key in boxes[index].keys)
          if (!entries.containsKey(key)) key,
      ]);
      await boxes[index].putAll(entries);
    } catch (e) {
      QPAppLogger.error('Failed to go back', tag: 'Store', error: e);
    }
  }
  return false;
}
