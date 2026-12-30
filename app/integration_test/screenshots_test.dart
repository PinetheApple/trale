// Screenshot tour: captures every marketing screen across a set of themes in
// both light and dark mode.  Each theme is fronted by its own demo persona
// (see screenshot_data.dart) so the shots cover losing, keeping and gaining
// weight rather than four recolourings of the same curve.
//
// Run via `make screenshots` (from app/), or directly:
//   flutter drive \
//     --driver=test_driver/screenshot_driver.dart \
//     --target=integration_test/screenshots_test.dart \
//     --device-id=<device-id> \
//     --dart-define=SCREENSHOT_FORM_FACTOR=phone \
//     --dart-define=SCREENSHOT_THEMES=water,berry,forest,amber
//
// PNGs land in the repo-root screenshots/ directory as
// `<form factor>/<theme>/<light|dark>/<NN_screen>.png`; the driver turns the
// slashes in each screenshot name into directories.
//
// On a foldable or tablet, the diary shows beside Today and settings beside
// their pages, so 01_today has both and 06_settings already shows the profile
// page.
//
// NOTE ON POINTER EVENTS:
//   binding.convertFlutterSurfaceToImage() is one-way inside a single
//   testWidgets body — the binding only reverts it in its own tearDown — and it
//   breaks subsequent taps (see integration_test/smoke_test.dart).  This tour
//   therefore never taps: themes are switched through TraleNotifier, tabs
//   through HomeState, and every page and sheet is opened by calling the
//   Navigator directly.
//
// The cached Home BuildContext is used deliberately across the whole tour: the
// Element stays mounted for the entire run, so the async-gap lint does not
// apply here.
// ignore_for_file: use_build_context_synchronously

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/main.dart' as app;
import 'package:trale/pages/home.dart';
import 'package:trale/pages/settings_chart.dart';
import 'package:trale/pages/settings_overview.dart';
import 'package:trale/pages/settings_profile.dart';
import 'package:trale/pages/settings_reminder.dart';
import 'package:trale/pages/settings_theme.dart';
import 'package:trale/widget/app_navigation.dart';
import 'package:trale/widget/log/log_sheet.dart';

import 'screenshot_data.dart';

/// Device class the tour runs on, naming the top folder of its shots; set with
/// `--dart-define=SCREENSHOT_FORM_FACTOR=...`.
const String _formFactor = String.fromEnvironment('SCREENSHOT_FORM_FACTOR');

/// The values [_formFactor] may take.
const Set<String> _formFactors = <String>{'phone', 'foldable', 'tablet'};

/// Comma-separated palette names to sweep, overridable with
/// `--dart-define=SCREENSHOT_THEMES=...`.
///
/// [QPCustomTheme.system] is deliberately not a sensible entry: it resolves to
/// the device's dynamic colour (or black), which is not reproducible.
const String _themeNames = String.fromEnvironment(
  'SCREENSHOT_THEMES',
  defaultValue: 'water,berry,forest,amber',
);

/// Parses [_themeNames], skipping unknown entries.
List<QPCustomTheme> _parseThemes() {
  final List<QPCustomTheme> themes = <QPCustomTheme>[];
  for (final String name in _themeNames.split(',')) {
    final QPCustomTheme? theme = name.trim().toQPCustomTheme();
    if (theme != null && theme != QPCustomTheme.system) {
      themes.add(theme);
    }
  }
  return themes.isEmpty ? <QPCustomTheme>[QPCustomTheme.water] : themes;
}

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final List<QPCustomTheme> themes = _parseThemes();

  /// Waits for the app to fully reach the Home screen (its navigation bar or
  /// rail visible).
  ///
  /// `pumpAndSettle()` is unusable here: the Splash screen awaits Hive I/O on a
  /// platform channel (the frame pipeline is idle meanwhile, so pumpAndSettle
  /// returns early) and the Home screen never settles because of the chart
  /// animations.
  Future<void> waitForApp(WidgetTester tester) async {
    const Duration pollInterval = Duration(milliseconds: 200);
    const Duration timeout = Duration(seconds: 60);
    final DateTime deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      await tester.pump(pollInterval);
      if (find
          .byWidgetPredicate(
            (Widget w) => w is AppNavigationBar || w is AppNavigationRail,
          )
          .evaluate()
          .isNotEmpty) {
        return;
      }
    }
  }

  testWidgets('capture screenshots for every theme in light and dark', (
    WidgetTester tester,
  ) async {
    expect(
      _formFactors,
      contains(_formFactor),
      reason: 'Set --dart-define=SCREENSHOT_FORM_FACTOR.',
    );

    // Must happen before app.main(): Preferences() is constructed as part of
    // TraleNotifier() inside runApp().  This swaps in an in-memory store, so
    // the run is reproducible and the device's real settings stay untouched.
    SharedPreferences.setMockInitialValues(
      demoPrefs(
        persona: demoPersonas.first,
        themeName: themes.first.name,
        nightMode: 'off',
      ),
    );

    app.main();
    await waitForApp(tester);
    await tester.pump(const Duration(seconds: 5));

    // Belt and braces: the changelog sheet should be suppressed by
    // qp_showChangelog/qp_lastBuildNumber, but taps still work at this point.
    if (find.byType(BottomSheet).evaluate().isNotEmpty) {
      await tester.tapAt(const Offset(200, 50));
      await tester.pump(const Duration(seconds: 3));
    }

    // Cache the handles the tour drives; their Elements outlive theme rebuilds.
    final HomeState home = tester.state<HomeState>(find.byType(Home));
    final BuildContext ctx = home.context;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      ctx,
      listen: false,
    );

    // The width from which settings show beside their pages.
    final bool wide = QPWindowSize.fromWidth(
      MediaQuery.sizeOf(ctx).width,
    ).isAtLeast(QPWindowSize.expanded);
    expect(
      wide,
      _formFactor != 'phone',
      reason: '${wide ? 'Wide' : 'Compact'} window on a $_formFactor',
    );

    /// Replaces the database content and user profile with [persona]'s.
    ///
    /// insertMeasurementList dedups, inserts in bulk and calls reinit() once
    /// — unlike insertMeasurement it triggers no notification or Health
    /// Connect side effects.  The target weight has to be applied after
    /// seeding: the set-date getter returns null unless that day actually
    /// carries a measurement, and the chart only draws its three-segment
    /// target ramp when it resolves.
    Future<void> applyPersona(DemoPersona persona) async {
      final List<Measurement> demo = persona.measurements();
      await MeasurementDatabase().deleteAllMeasurements();
      await MeasurementDatabase().insertMeasurementList(demo);
      await tester.pump(const Duration(seconds: 5));

      notifier
        ..userName = persona.name
        ..userHeight = persona.height
        ..weightGoal = persona.weightGoal
        ..targetWeightEnabled = true
        ..userTargetWeight = persona.targetWeight
        ..userTargetWeightDate = persona.targetDate()
        ..userTargetWeightSetDate = persona.targetSetDate(demo);
      await tester.pump(const Duration(seconds: 5));
    }

    await applyPersona(demoPersonas.first);

    /// Runs [action], lets the engine free-run for [wait], then repaints.
    ///
    /// Two frame sources have to be combined here:
    ///  * Entrance animations only advance while the real vsync drives the
    ///    pipeline, which is what [WidgetTester.runAsync] restores — under
    ///    plain `tester.pump()` they stay stuck at opacity 0.
    ///  * Only framework-driven pumps composite a new frame into the
    ///    FlutterImageView that `convertFlutterSurfaceToImage` installs;
    ///    without them every screenshot returns the same stale image.
    Future<void> live(Duration wait, [VoidCallback? action]) async {
      await tester.runAsync(() async {
        action?.call();
        await Future<void>.delayed(wait);
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
    }

    // Warm-up sweep over all three tabs.
    //
    // A tab's entrance animations (QPAnimateInEffect, bento cards) start on
    // a ticker that is still muted when the page is first mounted, and only
    // resume once the tab has been left again — so a tab captured on its
    // very first visit comes out blank.  Mounting each tab once here means
    // every capture below is a second visit, with the animations already
    // resolved.
    for (final HomePage page in HomePage.values.reversed) {
      await live(const Duration(seconds: 3), () => home.open(page));
    }

    // From here on: no taps (see the note at the top of this file).
    await binding.convertFlutterSurfaceToImage();
    await tester.pump();

    /// Settles the UI as far as it will go, then captures [name].
    Future<void> shoot(String name) async {
      await live(const Duration(seconds: 1));
      await binding.takeScreenshot(name);
    }

    /// Switches to [page] and captures it.
    Future<void> captureTab(String name, HomePage page) async {
      await live(const Duration(seconds: 3), () => home.open(page));
      await shoot(name);
    }

    /// Pushes [page], runs [then] on it, captures it, then pops back to Home.
    Future<void> capturePage(
      String name,
      Widget page, [
      VoidCallback? then,
    ]) async {
      await live(
        const Duration(seconds: 3),
        () => unawaited(
          Navigator.of(
            ctx,
          ).push<void>(MaterialPageRoute<void>(builder: (_) => page)),
        ),
      );
      if (then != null) {
        await live(const Duration(seconds: 3), then);
      }
      await shoot(name);
      await live(const Duration(seconds: 2), () => Navigator.of(ctx).pop());
    }

    /// Shows the settings page of the tile titled [title] beside the list.
    void openSetting(String title) => tester
        .widget<ListTile>(find.widgetWithText(QPGroupedListTile, title).first)
        .onTap!();

    /// Opens a sheet via [open], captures it, then closes it without saving.
    Future<void> captureSheet(String name, Future<void> Function() open) async {
      await live(const Duration(seconds: 3), () => unawaited(open()));
      await shoot(name);
      await live(const Duration(seconds: 2), () => Navigator.of(ctx).pop());
    }

    for (int i = 0; i < themes.length; i++) {
      final QPCustomTheme theme = themes[i];

      // Each theme gets its own persona, cycling when more themes than
      // personas are requested.  Re-applying the first persona on the first
      // pass is redundant but keeps every iteration identical.
      await applyPersona(demoPersonas[i % demoPersonas.length]);

      for (final ThemeMode mode in <ThemeMode>[
        ThemeMode.light,
        ThemeMode.dark,
      ]) {
        await live(const Duration(seconds: 3), () {
          notifier.theme = theme;
          notifier.themeMode = mode;
        });

        final String dir =
            '$_formFactor/${theme.name}/'
            '${mode == ThemeMode.dark ? 'dark' : 'light'}';

        await captureTab('$dir/01_today', HomePage.today);
        await captureTab('$dir/02_trends', HomePage.trends);
        await captureTab('$dir/03_diary', HomePage.diary);
        // Sheets and settings pages are opened from Today.
        await live(const Duration(seconds: 2), () => home.open(HomePage.today));
        await captureSheet('$dir/04_log', () => showLogSheet(ctx));
        await capturePage('$dir/05_profile', const ProfileSettingsPage());

        await capturePage('$dir/06_settings', const SettingsOverviewPage());
        if (wide) {
          await capturePage(
            '$dir/07_theme',
            const SettingsOverviewPage(),
            () => openSetting(ctx.l10n.theme),
          );
          await capturePage(
            '$dir/08_chart',
            const SettingsOverviewPage(),
            () => openSetting(ctx.l10n.trendAndChart),
          );
          await capturePage(
            '$dir/09_reminder',
            const SettingsOverviewPage(),
            () => openSetting(ctx.l10n.reminderTitle),
          );
        } else {
          await capturePage('$dir/07_theme', const ThemeSettingsPage());
          await capturePage('$dir/08_chart', const ChartSettingsPage());
          await capturePage('$dir/09_reminder', const ReminderSettingsPage());
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 45)));
}
