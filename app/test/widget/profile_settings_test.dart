import 'package:flutter_test/flutter_test.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/settings_profile.dart';

import '../helpers/widget_test_helper.dart';

void main() {
  tearDown(resetWidgetTestDependencies);

  testWidgets('a new target starts at the current weight', (
    WidgetTester tester,
  ) async {
    final TraleNotifier notifier = await setUpWidgetTestDependencies(
      measurements: dailyMeasurements((int daysAgo) => 76.3),
    );
    notifier.targetWeightEnabled = true;

    await tester.pumpWidget(
      buildTestApp(notifier: notifier, child: const ProfileSettingsPage()),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add target weight'));
    await tester.tap(find.text('Add target weight'));
    await tester.pumpAndSettle();

    expect(find.text('76.3 kg'), findsOneWidget);
  });
}
