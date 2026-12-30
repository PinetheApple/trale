import 'dart:async';

import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/app.dart';
// Holds an entry point the native side starts.
// ignore: unused_import
import 'package:trale/background.dart';
import 'package:trale/core/app_system.dart';
import 'package:trale/core/body_database.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/health_connect_service.dart';
import 'package:trale/core/language.dart';
import 'package:trale/core/log_requests.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/reminders.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/splash.dart';

/// Hive box name for persisted measurements.
const String measurementBoxName = 'measurements';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Before the settings load, as a reply to the reminder can change them too.
  await AppSystem().waitForDiary();

  // Populate QPLanguage.supportedLanguages from AppLocalizations.
  initLanguages();

  LogRequests().init();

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

/// Opens the boxes with all entries, which only one engine may do at a time.
Future<void> openDiary() async {
  await Hive.initFlutter();
  Hive
    ..registerAdapter<Measurement>(MeasurementAdapter())
    ..registerAdapter<BodyMeasurement>(BodyMeasurementAdapter())
    ..registerAdapter<BodyPart>(BodyPartAdapter())
    ..registerAdapter<Milestone>(MilestoneAdapter());
  await Hive.openBox<Measurement>(measurementBoxName);
  await Hive.openBox<BodyMeasurement>(BodyDatabase.name);
  await Hive.openBox<Milestone>(MilestoneDatabase.name);
}

Future<void> _initData() async {
  await openDiary();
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
