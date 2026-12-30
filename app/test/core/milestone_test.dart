import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/goal_draft.dart';
import 'package:trale/core/goal_milestones.dart';
import 'package:trale/core/interpolation.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/milestone_plan.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';

import '../helpers/service_locator.dart';
import '../helpers/widget_test_helper.dart';

void main() {
  group('milestonesBetween', () {
    test('takes round weights on the way and ends at the goal', () {
      expect(milestonesBetween(from: 85.7, target: 78, step: 2), <double>[
        84,
        82,
        80,
        78,
      ]);
      expect(milestonesBetween(from: 60, target: 66, step: 2), <double>[
        62,
        64,
        66,
      ]);
    });

    test('leaves out weights right beside the start and the goal', () {
      expect(milestonesBetween(from: 84.3, target: 77.5, step: 2), <double>[
        82,
        80,
        77.5,
      ]);
    });

    test('is round in the unit of the user', () {
      final double pound = TraleUnit.lb.scaling;
      expect(
        milestonesBetween(
          from: 187 * pound,
          target: 175 * pound,
          step: MilestoneStep.medium.sizeIn(TraleUnit.lb) * pound,
        ).map((double kg) => kg / pound),
        <Matcher>[closeTo(180, 1e-9), closeTo(175, 1e-9)],
      );
    });
  });

  group('A reached milestone', () {
    late Directory directory;
    late TraleNotifier notifier;
    final DateTime today = DateTime.now();

    Measurement entry(int daysAgo, double weight) => Measurement(
      weight: weight,
      date: DateTime(today.year, today.month, today.day - daysAgo, 7),
    );

    List<(double, int)> reached() => <(double, int)>[
      for (final Milestone m in MilestoneDatabase().records.reversed)
        (m.weight, daysBetween(m.day, today)),
    ];

    setUpAll(() {
      Hive
        ..registerAdapter(MeasurementAdapter())
        ..registerAdapter(MilestoneAdapter());
    });

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('milestone_test_');
      Hive.init(directory.path);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      ServiceLocator.registerForTesting(
        prefs: Preferences.forTesting(await SharedPreferences.getInstance()),
        db: MeasurementDatabase.forTesting(
          await Hive.openBox<Measurement>('measurements_test'),
        ),
        milestones: MilestoneDatabase.forTesting(
          testBox: await Hive.openBox<Milestone>('milestones_test'),
        ),
      );
      notifier = TraleNotifier()..interpolStrength = InterpolStrength.none;
      await MeasurementDatabase().insertMeasurementList(<Measurement>[
        for (int daysAgo = 30; daysAgo >= 1; daysAgo--)
          entry(daysAgo, 85.5 - (30 - daysAgo) * 0.1),
      ]);
      notifier.saveGoal(
        WeightGoal.lose,
        target: 80,
        start: entry(30, 1).date,
        step: MilestoneStep.medium,
      );
      await pumpEventQueue();
    });

    tearDown(() async {
      await Hive.deleteFromDisk();
      resetWidgetTestDependencies();
      directory.deleteSync(recursive: true);
    });

    test('has the day of the trend and no page if it is from before', () {
      expect(reached(), <(double, int)>[(84, 15)]);
      expect(MilestoneDatabase().pending, isNull);
    });

    test('stays when the weight, the entries or the trend change', () async {
      final MeasurementDatabase database = MeasurementDatabase();
      await database.insertMeasurement(entry(0, 86));
      notifier
        ..interpolStrength = InterpolStrength.strong
        ..milestoneStep = MilestoneStep.large;
      await pumpEventQueue();
      for (final SortedMeasurement old in database.sortedMeasurements.sublist(
        5,
      )) {
        await database.deleteMeasurement(old);
      }

      expect(reached(), <(double, int)>[(84, 15)]);
    });

    test('gets its page once a new weight takes the trend there', () async {
      await MeasurementDatabase().insertMeasurement(entry(0, 81.9));

      expect(reached(), <(double, int)>[(84, 15), (82, 0)]);
      expect(MilestoneDatabase().pending!.weight, 82);
    });

    test('goes with the entry that is undone right away', () async {
      final SaveResult saved = await MeasurementDatabase().insertMeasurement(
        entry(0, 81.9),
      );
      final List<Milestone> latest = MilestoneDatabase().latest;
      await MeasurementDatabase().deleteMeasurement(saved.entry!);
      await takeBackMilestones(latest);

      expect(reached(), <(double, int)>[(84, 15)]);
    });
  });
}
