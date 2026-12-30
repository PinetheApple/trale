import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/health_connect_service.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/reminders.dart';
import 'package:trale/main.dart';

/// Extend DateTime for faster comparison
extension DateTimeExtension on DateTime {
  /// check if two integers corresponds to same day
  bool sameDay(DateTime? other) {
    if (other == null) {
      return false;
    }
    return year == other.year && month == other.month && day == other.day;
  }
}

/// check if day is in list
bool dayInMeasurements(DateTime date, List<Measurement> measurements) =>
    measurements.any((Measurement m) => date.sameDay(m.date));

/// How storing a measurement ended.
enum SaveStatus {
  /// It is stored.
  saved,

  /// An identical measurement was stored before.
  duplicate,

  /// The storage reported an error, nothing changed.
  failed,
}

/// How storing a measurement ended, with the stored entry or the identical one
/// that was in its way.
typedef SaveResult = ({SaveStatus status, SortedMeasurement? entry});

/// Base class for measurement database
class MeasurementDatabaseBaseclass {
  /// Creates a [MeasurementDatabaseBaseclass].
  MeasurementDatabaseBaseclass();

  /// broadcast stream to track change of db
  final StreamController<List<Measurement>> _streamController =
      StreamController<List<Measurement>>.broadcast();

  /// get broadcast stream to track change of db
  StreamController<List<Measurement>> get streamController => _streamController;

  List<Measurement>? _measurements;

  /// get sorted measurements
  List<Measurement> get measurements =>
      _measurements == null ? <Measurement>[] : _measurements!
        ..sort((Measurement a, Measurement b) => b.compareTo(a));

  /// fire stream
  void fireStream() {
    streamController.add(measurements);
  }

  /// get mean measurements
  List<Measurement> averageMeasurements(List<Measurement> ms) {
    if (ms.isEmpty) {
      return ms;
    }

    final double meanWeight =
        ms.fold(0.0, (double sum, Measurement m) => sum + m.weight) / ms.length;
    return <Measurement>[
      for (final Measurement m in ms) m.apply(weight: meanWeight),
    ];
  }

  /// get number of measurements
  int get nMeasurements => measurements.length;

  /// is empty
  bool get isEmpty => measurements.isEmpty;

  /// date of latest measurement
  DateTime get lastDate => measurements.first.date;

  /// date of first measurement
  DateTime get firstDate => measurements.last.date;

  /// time span between first and last measurement in days
  int get measuredTimeSpan =>
      isEmpty ? 0 : lastDate.difference(firstDate).inDays;

  /// duration between first and last measurement
  Duration get measurementDuration =>
      isEmpty ? Duration.zero : lastDate.difference(firstDate);

  /// get largest measurement
  Measurement? get max {
    if (measurements.isEmpty) {
      return null;
    }
    return measurements.reduce(
      (Measurement current, Measurement next) =>
          current.weight > next.weight ? current : next,
    );
  }

  /// get lowest measurement
  Measurement? get min {
    if (measurements.isEmpty) {
      return null;
    }
    return measurements.reduce(
      (Measurement current, Measurement next) =>
          current.weight < next.weight ? current : next,
    );
  }
}

/// The measurements an import adds, and the stored ones, by key, that get a
/// note from it.
typedef ImportPlan = ({
  List<Measurement> added,
  Map<Object, Measurement> notes,
});

/// class providing an API to handle measurements stored in hive
class MeasurementDatabase extends MeasurementDatabaseBaseclass {
  /// singleton constructor
  factory MeasurementDatabase() => _instance;

  /// single instance creation
  MeasurementDatabase._internal();

  /// Constructor for testing with an injected Hive box.
  @visibleForTesting
  MeasurementDatabase.forTesting(this._testBox);

  /// Constructor for testing with an in-memory list of [Measurement]s.
  ///
  /// Bypasses Hive entirely: [measurements] and [sortedMeasurements] are
  /// pre-populated from [items] so no box access ever occurs.  Pass an empty
  /// list (or omit the argument) for an empty database.
  @visibleForTesting
  MeasurementDatabase.forTestingWithData([
    List<Measurement> items = const <Measurement>[],
  ]) : _testBox = null {
    final List<Measurement> sorted = List<Measurement>.from(items)
      ..sort((Measurement a, Measurement b) => b.compareTo(a));
    _measurements = sorted;
    _sortedMeasurements = <SortedMeasurement>[
      for (int i = 0; i < sorted.length; i++)
        SortedMeasurement(key: i, measurement: sorted[i]),
    ];
  }

  Box<Measurement>? _testBox;

  /// singleton instance
  static MeasurementDatabase _instance = MeasurementDatabase._internal();

  /// Replace the singleton instance for testing.
  @visibleForTesting
  static set testInstance(MeasurementDatabase instance) => _instance = instance;

  /// Reset the singleton instance after testing.
  @visibleForTesting
  static void resetInstance() {
    _instance = MeasurementDatabase._internal();
  }

  static const String _boxName = measurementBoxName;

  /// get box
  Box<Measurement> get box => _testBox ?? Hive.box<Measurement>(_boxName);

  /// The entry identical to [m], other than the one at [exceptKey].
  SortedMeasurement? _identicalTo(Measurement m, {Object? exceptKey}) =>
      sortedMeasurements
          .where(
            (SortedMeasurement other) =>
                other.key != exceptKey && other.measurement.isIdentical(m),
          )
          .firstOrNull;

  /// check if measurement exists on date
  bool existsMeasurementOnDate(DateTime date) =>
      dayInMeasurements(date, measurements);

  /// return
  Measurement? measurementOnDate(DateTime date) {
    for (final Measurement m in measurements) {
      if (date.sameDay(m.date)) {
        return m;
      }
    }
    return null;
  }

  /// Stores [m], unless another measurement is identical to it.
  Future<SaveResult> insertMeasurement(Measurement m) async {
    final SortedMeasurement? identical = _identicalTo(m);
    if (identical != null) {
      return (status: SaveStatus.duplicate, entry: identical);
    }
    final int key;
    try {
      key = await box.add(m);
    } catch (e) {
      QPAppLogger.error(
        'Failed to insert measurement',
        tag: 'Database',
        error: e,
      );
      return (status: SaveStatus.failed, entry: null);
    }
    await _onWeightStored(m);
    return (
      status: SaveStatus.saved,
      entry: SortedMeasurement(key: key, measurement: m),
    );
  }

  /// Replaces [old] with [m], unless another measurement is identical to [m].
  Future<SaveResult> replaceMeasurement(
    SortedMeasurement old,
    Measurement m,
  ) async {
    final SortedMeasurement? identical = _identicalTo(m, exceptKey: old.key);
    if (identical != null) {
      return (status: SaveStatus.duplicate, entry: identical);
    }
    try {
      await box.put(old.key, m);
    } catch (e) {
      QPAppLogger.error(
        'Failed to replace measurement',
        tag: 'Database',
        error: e,
      );
      return (status: SaveStatus.failed, entry: null);
    }
    // Health Connect holds no notes, so a changed note alone exports nothing.
    if (m.isIdentical(old.measurement)) {
      await reinit();
    } else {
      await _onWeightStored(m);
    }
    return (
      status: SaveStatus.saved,
      entry: SortedMeasurement(key: old.key, measurement: m),
    );
  }

  /// Puts [entry] back as it was before it was deleted or changed; false if
  /// the storage reports an error.
  ///
  /// Exports nothing: Health Connect still has its record from when the entry
  /// was stored, as deleting and changing entries removes none there.
  Future<bool> restoreMeasurement(SortedMeasurement entry) async {
    // A Health Connect import may have brought a deleted entry back already.
    final SortedMeasurement? twin = _identicalTo(
      entry.measurement,
      exceptKey: entry.key,
    );
    try {
      await box.put(entry.key, entry.measurement);
      if (twin != null && twin.measurement.note == null) {
        await box.delete(twin.key);
      }
    } catch (e) {
      QPAppLogger.error(
        'Failed to restore measurement',
        tag: 'Database',
        error: e,
      );
      return false;
    }
    await reinit();
    return true;
  }

  Future<void> _onWeightStored(Measurement m) async {
    await reinit();
    // Today's weight is in, so today's reminder has nothing left to ask for.
    skipTodaysWeightReminder();

    // Auto-export to Health Connect if enabled
    if (Preferences().healthConnectEnabled &&
        Preferences().healthConnectExportEnabled) {
      unawaited(HealthConnectService().exportMeasurement(m));
    }
  }

  /// What [insertMeasurementList] would do with [ms].
  ImportPlan planImport(List<Measurement> ms) {
    final Map<double, List<SortedMeasurement>> stored =
        <double, List<SortedMeasurement>>{};
    for (final SortedMeasurement entry in sortedMeasurements) {
      stored
          .putIfAbsent(entry.measurement.weight, () => <SortedMeasurement>[])
          .add(entry);
    }
    final List<Measurement> added = <Measurement>[];
    final Map<Object, Measurement> notes = <Object, Measurement>{};
    final Map<double, List<Measurement>> seen = <double, List<Measurement>>{};
    for (final Measurement m in ms) {
      final SortedMeasurement? twin = stored[m.weight]
          ?.where((SortedMeasurement s) => s.measurement.isIdentical(m))
          .firstOrNull;
      if (twin != null) {
        if (twin.measurement.note == null && m.note != null) {
          notes[twin.key as Object] = twin.measurement.apply(note: m.note);
        }
        continue;
      }
      final List<Measurement> same = seen.putIfAbsent(
        m.weight,
        () => <Measurement>[],
      );
      if (!same.any(m.isIdentical)) {
        same.add(m);
        added.add(m);
      }
    }
    return (added: added, notes: notes);
  }

  /// Adds those of [ms] that are new; a stored measurement without a note
  /// takes the note of an identical one in [ms].
  ///
  /// Returns how many were added, or null if the storage reports an error,
  /// which leaves the entries as they were.
  Future<int?> insertMeasurementList(List<Measurement> ms) async {
    final ImportPlan plan = planImport(ms);
    if (plan.added.isEmpty && plan.notes.isEmpty) {
      return 0;
    }
    try {
      final Iterable<int> keys = await box.addAll(plan.added);
      try {
        await box.putAll(plan.notes);
      } catch (_) {
        await box.deleteAll(keys);
        rethrow;
      }
    } catch (e) {
      QPAppLogger.error(
        'Failed to insert measurements',
        tag: 'Database',
        error: e,
      );
      return null;
    }
    await reinit();
    return plan.added.length;
  }

  /// Deletes [m]; false if the storage reports an error.
  Future<bool> deleteMeasurement(SortedMeasurement m) async {
    try {
      await box.delete(m.key);
    } catch (e) {
      QPAppLogger.error(
        'Failed to delete measurement',
        tag: 'Database',
        error: e,
      );
      return false;
    }
    await reinit();
    return true;
  }

  /// Deletes all measurements; false if the storage reports an error.
  Future<bool> deleteAllMeasurements() async {
    try {
      await box.clear();
    } catch (e) {
      QPAppLogger.error(
        'Failed to delete all measurements',
        tag: 'Database',
        error: e,
      );
      return false;
    }
    await reinit();
    return true;
  }

  /// re initialize database
  Future<void> reinit() async {
    _measurements = null;
    _sortedMeasurements = null;

    // recalc all
    init();

    // update interpolation (computed in a background isolate)
    await MeasurementInterpolation().reinitAsync();
    MeasurementStats().reinit();

    // fire stream
    fireStream();
  }

  /// initialize database
  void init() {
    measurements;
    sortedMeasurements;
  }

  @override
  // ignore: overridden_fields
  List<Measurement>? _measurements;

  /// get sorted measurements
  @override
  List<Measurement> get measurements =>
      _measurements ??= box.values.toList()
        ..sort((Measurement a, Measurement b) => b.compareTo(a));

  List<SortedMeasurement>? _sortedMeasurements;

  /// get sorted measurements, key tuples
  List<SortedMeasurement> get sortedMeasurements =>
      _sortedMeasurements ??= <SortedMeasurement>[
        for (final dynamic key in box.keys)
          SortedMeasurement(key: key, measurement: box.get(key)!),
      ]..sort((SortedMeasurement a, SortedMeasurement b) => b.compareTo(a));

  /// date of latest measurement
  @override
  DateTime get lastDate => sortedMeasurements.first.measurement.date;

  /// date of first measurement
  @override
  DateTime get firstDate => sortedMeasurements.last.measurement.date;

  /// get largest measurement
  Measurement get latestMeasurement => sortedMeasurements.first.measurement;
}
