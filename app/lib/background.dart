import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPAppLogger;
import 'package:trale/core/app_system.dart';
import 'package:trale/core/goal_milestones.dart';
import 'package:trale/core/health_connect_service.dart';
import 'package:trale/core/language.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/system_link.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/main.dart';

/// Stores what was typed in the reminder while the app is closed.
///
/// Runs in an engine without a screen, which the native side starts only while
/// the app has none, and ends once this says it is done.
@pragma('vm:entry-point')
Future<void> handleRepliesInBackground() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppSystem system = AppSystem();
  try {
    initLanguages();
    await initializeDateFormatting();
    final TraleNotifier notifier = TraleNotifier();
    await notifier.prefs.loaded;
    await openDiary();
    await HealthConnectService().init();
    await MeasurementDatabase().reinit();
    restorePendingMilestone();
    final SystemLink link = SystemLink(notifier);
    do {
      await link.handleReplies();
      await MeasurementDatabase().lastExport;
      keepPendingMilestone();
    } while (!await system.finishReplies());
  } catch (e) {
    QPAppLogger.error('Failed to handle replies', tag: 'Reply', error: e);
    // They stay in the queue for the next start.
    await system.finishReplies(isForced: true);
  }
}
