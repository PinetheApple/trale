import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/goal_setup_page.dart';

import '../helpers/widget_test_helper.dart';

void main() {
  late TraleNotifier notifier;
  final DateTime start = DateTime.now().subtract(const Duration(days: 20));

  setUp(() async {
    notifier = await setUpWidgetTestDependencies(
      measurements: <Measurement>[
        Measurement(weight: 82, date: start),
        for (int day = 0; day < 5; day++)
          Measurement(
            weight: 81,
            date: DateTime.now().subtract(Duration(days: day)),
          ),
      ],
    );
    notifier.targetWeightEnabled = true;
    notifier.userTargetWeight = 78;
    notifier.userTargetWeightSetDate = start;
  });

  tearDown(resetWidgetTestDependencies);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openSetup(WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(
        notifier: notifier,
        child: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const GoalSetupPage(isNew: false),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tap(tester, find.text('open'));
  }

  testWidgets('saving an unchanged goal keeps its start', (
    WidgetTester tester,
  ) async {
    await openSetup(tester);
    await tap(tester, find.text('Save goal'));

    expect(find.byType(GoalSetupPage), findsNothing);
    expect(notifier.userTargetWeightSetDate, start);
  });

  testWidgets('a target below the limit cannot be saved', (
    WidgetTester tester,
  ) async {
    await openSetup(tester);
    await tap(tester, find.text('78.0'));
    for (final String key in '49.9'.split('')) {
      await tap(tester, find.widgetWithText(ElevatedButton, key));
    }

    await tap(tester, find.text('Save goal'));

    expect(find.byType(GoalSetupPage), findsOneWidget);
    expect(notifier.userTargetWeight, 78);
  });
}
