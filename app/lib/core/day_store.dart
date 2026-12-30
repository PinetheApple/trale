import 'package:hive_ce/hive.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPAppLogger;

/// Records of single days in a box of their own.
abstract class DayStore<T> {
  /// Creates the store, on [testBox] or on [testRecords] without a box in
  /// tests.
  DayStore({this.testBox, List<T>? testRecords}) {
    if (testRecords != null) {
      _records = _sorted(testRecords);
    }
  }

  /// Takes the place of the box called [boxName].
  final Box<T>? testBox;

  /// Name of the box.
  String get boxName;

  /// Compares two records by when they are from, the earlier one first.
  int compare(T a, T b);

  /// The key of [record]; the same one for records that cannot both exist.
  String keyOf(T record);

  /// The box with the records.
  Box<T> get box => testBox ?? Hive.box<T>(boxName);

  List<T>? _records;

  /// All records, newest first.
  List<T> get records => _records ??= _sorted(box.values);

  List<T> _sorted(Iterable<T> records) =>
      records.toList()..sort((T a, T b) => compare(b, a));

  /// Whether there is a record at the key of [record].
  bool has(T record) {
    final String key = keyOf(record);
    return records.any((T other) => keyOf(other) == key);
  }

  /// Stores [records], instead of those at the same keys; false if the storage
  /// reports an error.
  Future<bool> putAll(Iterable<T> records) => _change(
    (Box<T> box) => box.putAll(<String, T>{
      for (final T record in records) keyOf(record): record,
    }),
  );

  /// Deletes [records]; false if the storage reports an error.
  Future<bool> deleteAll(Iterable<T> records) =>
      _change((Box<T> box) => box.deleteAll(records.map(keyOf)));

  /// Reads the records again with the next use.
  void reload() => _records = null;

  Future<bool> _change(Future<void> Function(Box<T> box) change) async {
    try {
      await change(box);
    } catch (e) {
      QPAppLogger.error('Failed to change $boxName', tag: 'Store', error: e);
      return false;
    }
    reload();
    return true;
  }
}
