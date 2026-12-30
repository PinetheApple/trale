import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';

import '../helpers/widget_test_helper.dart';

void main() {
  late Box<Measurement> box;

  setUpAll(() => Hive.registerAdapter(MeasurementAdapter()));

  setUp(() async {
    await setUpWidgetTestDependencies();
    // Given its bytes, a box stays in memory.
    box = await Hive.openBox<Measurement>('undo_test', bytes: Uint8List(0));
    await box.addAll(<Measurement>[
      Measurement(weight: 81.29, date: DateTime(2026, 12, 11, 6, 40)),
      Measurement(
        weight: 81.5,
        date: DateTime(2026, 12, 12, 6, 50, 12),
        note: 'Long run, 12 km',
      ),
    ]);
    MeasurementDatabase.testInstance = MeasurementDatabase.forTesting(box);
  });

  tearDown(() async {
    resetWidgetTestDependencies();
    await box.close();
  });

  /// Everything stored, by key.
  Map<Object?, Object> stored() => <Object?, Object>{
    for (final Object? key in box.keys)
      key: (box.get(key)!.weight, box.get(key)!.date, box.get(key)!.note),
  };

  SortedMeasurement latest() => MeasurementDatabase().sortedMeasurements.first;

  test('undoing a deletion brings back the entry with note and time', () async {
    final Map<Object?, Object> before = stored();
    final SortedMeasurement entry = latest();

    await MeasurementDatabase().deleteMeasurement(entry);
    expect(stored(), hasLength(1));
    await MeasurementDatabase().restoreMeasurement(entry);

    expect(stored(), before);
  });

  test('undoing an edit brings back what was changed', () async {
    final Map<Object?, Object> before = stored();
    final SortedMeasurement entry = latest();

    final SaveResult result = await MeasurementDatabase().replaceMeasurement(
      entry,
      Measurement(weight: 80, date: DateTime(2026, 12, 13, 7)),
    );
    expect(result.status, SaveStatus.saved);
    expect(stored(), hasLength(2));
    await MeasurementDatabase().restoreMeasurement(entry);

    expect(stored(), before);
  });

  test('undoing a new entry leaves the others', () async {
    final Map<Object?, Object> before = stored();

    final SaveResult result = await MeasurementDatabase().insertMeasurement(
      Measurement(weight: 80.9, date: DateTime(2026, 12, 13, 7)),
    );
    await MeasurementDatabase().deleteMeasurement(result.entry!);

    expect(stored(), before);
  });

  test('undoing a deletion replaces the copy an import brought back', () async {
    final Map<Object?, Object> before = stored();
    final SortedMeasurement entry = latest();

    await MeasurementDatabase().deleteMeasurement(entry);
    await MeasurementDatabase().insertMeasurementList(<Measurement>[
      Measurement(
        weight: entry.measurement.weight,
        date: entry.measurement.date,
      ),
    ]);
    await MeasurementDatabase().restoreMeasurement(entry);

    expect(stored(), before);
  });

  test('an edit onto an identical entry changes nothing', () async {
    final Map<Object?, Object> before = stored();
    final SortedMeasurement other =
        MeasurementDatabase().sortedMeasurements.last;

    final SaveResult result = await MeasurementDatabase().replaceMeasurement(
      latest(),
      other.measurement,
    );

    expect(result.status, SaveStatus.duplicate);
    expect(result.entry!.key, other.key);
    expect(stored(), before);
  });
}
