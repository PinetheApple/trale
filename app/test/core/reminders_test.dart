import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TimeOfDay;
import 'package:quantumphysique/quantumphysique.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/reminders.dart';

import '../helpers/service_locator.dart';

/// Notification service that records what it was asked to do instead of
/// talking to the platform.
class _FakeService extends QPNotificationService {
  _FakeService() : super.forTesting();

  final List<int> cancelled = <int>[];

  @override
  Future<void> cancel(int id) async => cancelled.add(id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeService service;

  Future<void> seedPrefs(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    final Preferences prefs = Preferences.forTesting(
      await SharedPreferences.getInstance(),
    );
    ServiceLocator.registerForTesting(
      prefs: prefs,
      db: MeasurementDatabase.forTestingWithData(),
    );
    QPReminderRegistry().attach(prefs);
  }

  setUp(() {
    service = _FakeService();
    QPNotificationService.testInstance = service;
  });

  tearDown(() {
    QPReminderRegistry().resetForTesting();
    QPNotificationService.resetInstance();
    // Not ServiceLocator.reset(): rebuilding MeasurementInterpolation reads
    // the Hive box these tests never open.
    Preferences.resetInstance();
    MeasurementDatabase.resetInstance();
  });

  test('drops the ids of pre-registry builds once', () async {
    await seedPrefs(<String, Object>{});

    await cancelFormerWeightReminders();

    expect(service.cancelled, <int>[1001, 1002, 1003, 1004, 1005, 1006, 1007]);
    expect(Preferences().legacyReminderIdsCleared, isTrue);

    service.cancelled.clear();
    await cancelFormerWeightReminders();

    expect(service.cancelled, isEmpty);
  });

  test('reminds to measure in steps from the last measurement', () {
    List<DateTime> times({required DateTime now, DateTime? pausedUntil}) =>
        measureReminderTimes(
          last: DateTime.utc(2026, 12, 12),
          weeks: 2,
          time: const TimeOfDay(hour: 7, minute: 0),
          now: now,
          pausedUntil: pausedUntil,
        );

    expect(times(now: DateTime(2026, 12, 14)).take(2), <DateTime>[
      DateTime(2026, 12, 26, 7),
      DateTime(2027, 1, 9, 7),
    ]);
    // Without a measurement since, the next step counts.
    expect(
      times(now: DateTime(2026, 12, 26, 8)).first,
      DateTime(2027, 1, 9, 7),
    );
    expect(
      times(
        now: DateTime(2026, 12, 14),
        pausedUntil: DateTime(2026, 12, 28),
      ).take(2),
      <DateTime>[DateTime(2026, 12, 28, 7), DateTime(2027, 1, 11, 7)],
    );
  });
}
