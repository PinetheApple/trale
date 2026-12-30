// Integration tests: smoke flow on a real Android device or emulator.
//
// Run via flutter drive (from app/):
//   flutter drive \
//     --driver=test_driver/integration_test.dart \
//     --target=integration_test/smoke_test.dart \
//     --device-id=<device-id>
//
// Screenshots are saved to app/screenshots/ by the driver and uploaded as
// CI artifacts so they can be inspected after each run.
//
// In CI the emulator is started by reactivecircus/android-emulator-runner with
// a fresh data partition, so Hive contains no prior measurements.
//
// NOTE ON REPRODUCIBILITY:
//   The "add measurement" test inserts a record with DateTime.now().  On the
//   CI emulator this is always a clean state.  The test does NOT mock the clock
//   because (a) integration tests run against the real app binary, and (b) each
//   CI run starts with a wiped emulator.  If you re-run on a real device with
//   existing data the test still passes: a new timestamp is used every time.

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:trale/main.dart' as app;
import 'package:trale/pages/first_run_page.dart';
import 'package:trale/widget/app_navigation.dart';
import 'package:trale/widget/diary/diary_entry_row.dart';

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  /// Waits for the app to fully reach its first screen: the first run on a
  /// clean device, else Today (navigation visible).
  ///
  /// `pumpAndSettle()` alone is insufficient here because the Splash screen
  /// awaits Hive I/O on a platform channel.  While that I/O is in flight the
  /// Flutter frame pipeline is idle, so `pumpAndSettle` returns "settled"
  /// before the navigation to Home has occurred.  Instead we poll by pumping
  /// small increments and checking for both screens on each iteration.
  Future<void> waitForApp(WidgetTester tester) async {
    const Duration pollInterval = Duration(milliseconds: 200);
    const Duration timeout = Duration(seconds: 30);
    final DateTime deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      await tester.pump(pollInterval);
      if (find.byType(AppNavigationBar).evaluate().isNotEmpty ||
          find.byType(FirstRunPage).evaluate().isNotEmpty) {
        return;
      }
    }
  }

  bool surfaceConverted = false;

  /// Takes a named PNG screenshot via the test driver.
  ///
  /// [convertFlutterSurfaceToImage] must be called exactly once before the
  /// first [takeScreenshot] call when running under `flutter drive`.
  Future<void> screenshot(WidgetTester tester, String name) async {
    if (!surfaceConverted) {
      await binding.convertFlutterSurfaceToImage();
      await tester.pump();
      surfaceConverted = true;
    }
    await binding.takeScreenshot(name);
  }

  // -------------------------------------------------------------------------
  // Tests
  // -------------------------------------------------------------------------

  group('Smoke flow', () {
    // Each testWidgets in an integration test runs in the same isolate. Hive
    // is opened once by app.main() in the first test; subsequent tests reuse
    // the already-open box.  Therefore we run all steps in a single test to
    // keep the flow sequential and the state predictable.
    testWidgets('launch → first run → add → verify in list → navigate tabs', (
      WidgetTester tester,
    ) async {
      app.main();
      await waitForApp(tester);
      // Use a bounded pump instead of pumpAndSettle: the first screen has
      // ongoing animations (chart, etc.) that never fully settle.
      await tester.pump(const Duration(seconds: 5));

      // ── 0. First run: a weight, no goal and no reminder ─────────────────
      if (find.byType(FirstRunPage).evaluate().isNotEmpty) {
        for (final String button in <String>[
          'Save my first weight',
          'Skip',
          'Skip',
        ]) {
          await tester.tap(find.text(button));
          await tester.pump(const Duration(seconds: 2));
        }
      }

      // ── 1. Today screen ─────────────────────────────────────────────────
      // The navigation bar at the bottom is the structural landmark we key on.
      expect(find.byType(AppNavigationBar), findsOneWidget);

      // ── 2. Count measurements before adding ─────────────────────────────
      // Navigate to Diary tab to capture the current count so we can
      // verify +1 after the insert.
      await tester.tap(find.text('Diary'));
      await tester.pump(const Duration(seconds: 5));
      final int countBefore = find.byType(DiaryEntryRow).evaluate().length;

      // Return to Today before opening the sheet.
      await tester.tap(find.text('Today'));
      await tester.pump(const Duration(seconds: 5));

      // ── 3. Open the sheet to log a weight ───────────────────────────────
      await tester.tap(find.text('Log'));
      await tester.pump(const Duration(seconds: 5));

      // The weight of the first run again would be a duplicate.
      await tester.tap(find.text('0.1').last);
      await tester.pump(const Duration(seconds: 1));

      // The button names the weight it saves.
      final Finder save = find.textContaining(RegExp('^Save '));
      expect(save, findsOneWidget);

      // ── 4. Save the weight ──────────────────────────────────────────────
      await tester.tap(save);
      await tester.pump(const Duration(seconds: 5));

      expect(find.byType(AppNavigationBar), findsOneWidget);

      // ── 5. Verify measurement appeared in the list ──────────────────────
      await tester.tap(find.text('Diary'));
      await tester.pump(const Duration(seconds: 5));

      // The list must have grown by exactly one entry.
      expect(
        find.byType(DiaryEntryRow),
        findsNWidgets(countBefore + 1),
        reason:
            'A new DiaryEntryRow should appear after inserting a '
            'measurement.',
      );

      // ── 6. Navigate to Trends tab ─────────────────────────────────
      await tester.tap(find.text('Trends'));
      await tester.pump(const Duration(seconds: 10));

      expect(find.byType(AppNavigationBar), findsOneWidget);

      // ── Screenshots ────────────────────────────────────────────────────
      // IMPORTANT: convertFlutterSurfaceToImage() (called on the first
      // screenshot) adds an IgnorePointer to the root widget tree, which
      // breaks all subsequent pointer events.  Screenshots must therefore be
      // taken AFTER all interactions and assertions are complete.
      // We are currently on the Trends tab; capture it first, then
      // navigate to the remaining tabs for their screenshots.
      await screenshot(tester, '03_trends_tab');

      await tester.tap(find.text('Diary'));
      await tester.pump(const Duration(seconds: 10));
      await screenshot(tester, '04_diary_tab');

      await tester.tap(find.text('Today'));
      await tester.pump(const Duration(seconds: 10));
      await screenshot(tester, '05_today_tab');
    });
  });
}
