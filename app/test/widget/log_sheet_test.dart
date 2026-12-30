import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trale/core/bidi.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/widget/log/log_sheet.dart';

import '../helpers/widget_test_helper.dart';

void main() {
  late TraleNotifier notifier;
  late Box<Measurement> box;

  setUp(() async {
    notifier = await setUpWidgetTestDependencies();
    // Given its bytes, a box stays in memory.
    box = await Hive.openBox<Measurement>('log_test', bytes: Uint8List(0));
    await box.add(
      Measurement(
        weight: 81.234,
        date: DateTime(2026, 12, 12, 6, 50, 12),
        note: 'Long run',
      ),
    );
    MeasurementDatabase.testInstance = MeasurementDatabase.forTesting(box);
  });

  tearDown(() async {
    resetWidgetTestDependencies();
    await box.close();
  });

  Future<void> openSheet(
    WidgetTester tester,
    Future<void> Function(BuildContext context) show,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        notifier: notifier,
        child: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => show(context),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  /// Taps [label] and lets the storage and the trend finish.
  Future<void> save(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text(label));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
  }

  testWidgets('a typed weight follows the precision setting', (
    WidgetTester tester,
  ) async {
    notifier.unitPrecision = TraleUnitPrecision.double;
    await openSheet(tester, showLogSheet);

    await tester.tap(find.text('81.25'));
    await tester.pumpAndSettle();
    for (final String key in '75.15'.split('')) {
      await tester.tap(find.widgetWithText(ElevatedButton, key));
      await tester.pump();
    }
    await save(tester, 'Save ${isolated('75.15 kg')}');

    expect(box.values.last.weight, closeTo(75.15, 1e-9));
  });

  testWidgets('editing the note leaves weight and time as they were', (
    WidgetTester tester,
  ) async {
    final SortedMeasurement entry =
        MeasurementDatabase().sortedMeasurements.single;
    await openSheet(
      tester,
      (BuildContext context) => showEditSheet(context, entry),
    );

    await tester.enterText(find.byType(TextField), 'Long run, 12 km');
    await save(tester, 'Save');

    final Measurement stored = box.values.single;
    expect(stored.weight, 81.234);
    expect(stored.date, entry.measurement.date);
    expect(stored.note, 'Long run, 12 km');
  });
}
