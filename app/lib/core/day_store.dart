import 'package:hive_ce/hive.dart';
import 'package:trale/core/box_change.dart';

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

  /// Those of [records] whose keys are free, one of each.
  List<T> newOf(Iterable<T> records) {
    final Set<String> taken = this.records.map(keyOf).toSet();
    return <T>[
      for (final T record in records)
        if (taken.add(keyOf(record))) record,
    ];
  }

  /// Writes [records] to the box; throws if the storage reports an error.
  Future<void> write(Iterable<T> records) => box.putAll(<String, T>{
    for (final T record in records) keyOf(record): record,
  });

  /// Stores [put], instead of those at the same keys, and deletes [delete];
  /// false, with nothing changed, if the storage reports an error.
  Future<bool> change({
    Iterable<T> put = const <Never>[],
    Iterable<T> delete = const <Never>[],
  }) async {
    final bool isDone = await changeTogether(<Box<dynamic>>[box], () async {
      await box.deleteAll(delete.map(keyOf).toList());
      await write(put);
    });
    if (isDone) {
      reload();
    }
    return isDone;
  }

  /// Reads the records again with the next use.
  void reload() => _records = null;
}
