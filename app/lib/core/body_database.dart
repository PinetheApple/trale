import 'package:flutter/foundation.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/day_store.dart';
import 'package:trale/core/iso_day.dart';
import 'package:trale/core/measurement_database.dart';

/// The measurements of the body, one of each part a day.
class BodyDatabase extends DayStore<BodyMeasurement> {
  /// singleton constructor
  factory BodyDatabase() => _instance;

  BodyDatabase._internal();

  /// Constructor for testing with an injected box or with records only.
  @visibleForTesting
  BodyDatabase.forTesting({super.testBox, super.testRecords});

  static BodyDatabase _instance = BodyDatabase._internal();

  /// Replace the singleton instance for testing.
  @visibleForTesting
  static set testInstance(BodyDatabase instance) => _instance = instance;

  /// Reset the singleton instance after testing.
  @visibleForTesting
  static void resetInstance() => _instance = BodyDatabase._internal();

  /// Name of the box.
  static const String name = 'body_measurements';

  @override
  String get boxName => name;

  /// Those of one day are in the order of [BodyPart].
  @override
  int compare(BodyMeasurement a, BodyMeasurement b) {
    final int days = a.day.compareTo(b.day);
    return days != 0 ? days : b.part.index.compareTo(a.part.index);
  }

  @override
  String keyOf(BodyMeasurement record) =>
      <String>[record.part.name, isoDay(record.day)].join(':');

  /// The measurements of [part], newest first.
  List<BodyMeasurement> of(BodyPart part) => <BodyMeasurement>[
    for (final BodyMeasurement record in records)
      if (record.part == part) record,
  ];

  /// The measurement of [part] on [day], null if there is none.
  BodyMeasurement? on(BodyPart part, DateTime day) => records
      .where(
        (BodyMeasurement record) =>
            record.part == part && daysBetween(record.day, day) == 0,
      )
      .firstOrNull;

  /// Stores [after] instead of [before], which undoes the change the other
  /// way round; false, with nothing changed, if the storage reports an error.
  Future<bool> replace({
    required List<BodyMeasurement> before,
    required List<BodyMeasurement> after,
  }) async {
    final Set<String> kept = after.map(keyOf).toSet();
    final bool isDone = await change(
      put: after,
      delete: before.where(
        (BodyMeasurement record) => !kept.contains(keyOf(record)),
      ),
    );
    if (isDone) {
      MeasurementDatabase().fireStream();
    }
    return isDone;
  }
}
