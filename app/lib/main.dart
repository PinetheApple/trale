import 'dart:async';

import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/app.dart';
import 'package:trale/core/body_database.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/health_connect_service.dart';
import 'package:trale/core/language.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/quick_actions_service.dart';
import 'package:trale/core/reminders.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/splash.dart';

/// Hive box name for persisted measurements.
const String measurementBoxName = 'measurements';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Populate QPLanguage.supportedLanguages from AppLocalizations.
  initLanguages();

  // Register the home-screen app shortcut callback (long-press launcher icon).
  QuickActionsService().init();

  runApp(
    TraleApp(
      notifier: TraleNotifier(),
      // Monochrome trale icon for the notification tray.
      notificationIcon: '@drawable/ic_notification',
      onInit: _initData,
      home: const Splash(),
      onGenerateRoute: buildReminderRoute,
    ),
  );
}

Future<void> _initData() async {
  await Hive.initFlutter();
  Hive
    ..registerAdapter<Measurement>(MeasurementAdapter())
    ..registerAdapter<BodyMeasurement>(BodyMeasurementAdapter())
    ..registerAdapter<BodyPart>(BodyPartAdapter())
    ..registerAdapter<Milestone>(MilestoneAdapter());
  await Hive.openBox<Measurement>(measurementBoxName);
  await Hive.openBox<BodyMeasurement>(BodyDatabase.name);
  await Hive.openBox<Milestone>(MilestoneDatabase.name);
  try {
    await HealthConnectService().init();
    if (Preferences().healthConnectEnabled &&
        Preferences().healthConnectImportEnabled) {
      unawaited(HealthConnectService().importMeasurements(days: 30));
    }
  } catch (e) {
    QPAppLogger.error(
      'HealthConnectService init failed',
      tag: 'Main',
      error: e,
    );
  }
}
