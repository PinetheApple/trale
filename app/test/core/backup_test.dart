import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trale/core/backup.dart';
import 'package:trale/core/body_database.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/import_file.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/milestone_plan.dart';
import 'package:trale/core/palette.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/today_row.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/user_data.dart';

import '../helpers/service_locator.dart';
import '../helpers/widget_test_helper.dart';

/// An empty box that cannot store anything.
class _FullBox extends Fake implements Box<Milestone> {
  @override
  Iterable<Milestone> get values => const <Milestone>[];

  @override
  Iterable<dynamic> get keys => const <dynamic>[];

  @override
  int get length => 0;

  @override
  Map<dynamic, Milestone> toMap() => <dynamic, Milestone>{};

  @override
  Future<void> deleteAll(Iterable<dynamic> keys) async {}

  @override
  Future<void> putAll(Map<dynamic, Milestone> entries) async {
    if (entries.isNotEmpty) {
      throw HiveError('No space left');
    }
  }
}

void main() {
  group('Backup', () {
    late Directory tempDir;
    late Box<Measurement> box;
    late Box<BodyMeasurement> bodyBox;
    late Box<Milestone> milestoneBox;
    late Preferences prefs;

    final BodyMeasurement waist = BodyMeasurement(
      part: BodyPart.waist,
      value: 88.5,
      day: DateTime(2024, 6, 8),
    );
    final Milestone milestone = Milestone(
      weight: 64,
      day: DateTime(2024, 6, 9),
      startWeight: 65,
      startDay: DateTime(2024, 6),
      isGoal: false,
    );

    setUpAll(() {
      Hive
        ..registerAdapter(MeasurementAdapter())
        ..registerAdapter(BodyMeasurementAdapter())
        ..registerAdapter(BodyPartAdapter())
        ..registerAdapter(MilestoneAdapter());
    });

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('hive_test_');
      Hive.init(tempDir.path);
      box = await Hive.openBox<Measurement>('measurements_test');
      bodyBox = await Hive.openBox<BodyMeasurement>('body_test');
      milestoneBox = await Hive.openBox<Milestone>('milestones_test');
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = Preferences.forTesting(await SharedPreferences.getInstance());
      Preferences.testInstance = prefs;
      ServiceLocator.registerForTesting(
        db: MeasurementDatabase.forTesting(box),
        body: BodyDatabase.forTesting(testBox: bodyBox),
        milestones: MilestoneDatabase.forTesting(testBox: milestoneBox),
      );
    });

    tearDown(() async {
      resetWidgetTestDependencies();
      await Hive.deleteFromDisk();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('writes the settings and one user with its measurements', () async {
      await box.add(Measurement(weight: 75.0, date: DateTime(2024, 1, 1)));
      // No settings: every default a backup compares with matches the one
      // loadDefaultSettings writes.
      expect(jsonDecode(Backup.current().toJsonString()), <String, Object>{
        'app': 'pine-trale',
        'version': 2,
        'settings': <String, Object>{},
        'users': <Object>[
          <String, Object>{
            'settings': <String, Object>{},
            'measurements': <Object>[
              <String, Object>{
                'date': '2024-01-01T00:00:00.000',
                'weight_kg': 75.0,
              },
            ],
            'body_measurements': <Object>[],
            'milestones': <Object>[],
          },
        ],
      });
    });

    test('rejects a backup of an unknown version', () {
      for (final (String app, int version) in <(String, int)>[
        ('trale', 2),
        ('pine-trale', 1),
        ('pine-trale', 3),
      ]) {
        expect(
          () => Backup.parse(
            '{"app": "$app", "version": $version, '
            '"users": [{"measurements": []}]}',
          ),
          throwsA(isA<UnknownBackupFormat>()),
          reason: '$app $version',
        );
      }
    });

    test('restores a note to the same measurement stored without it', () async {
      await box.add(Measurement(weight: 64.5, date: DateTime(2024, 6, 8, 6)));
      const String backup =
          '{"app": "trale", "version": 1, "users": [{"measurements": [{'
          '"date": "2024-06-08T06:00:00.000", "weight_kg": 64.5, '
          '"note": "After breakfast"}]}]}';

      final int? added = await MeasurementDatabase().insertMeasurementList(
        Backup.parse(backup).measurements,
      );

      expect(added, 0);
      expect(box.values.single.note, 'After breakfast');
    });

    test('a failed import changes nothing', () async {
      await box.add(Measurement(weight: 75.0, date: DateTime(2024, 1, 1)));
      final MeasurementDatabase database = MeasurementDatabase();
      await database.reinit();
      await box.close();

      final int? added = await database.insertMeasurementList(<Measurement>[
        Measurement(weight: 74.0, date: DateTime(2024, 1, 2)),
      ]);

      expect(added, isNull);
      box = await Hive.openBox<Measurement>('measurements_test');
      expect(box.values.single.weight, 75.0);
    });

    test('reads back the exported measurements and settings', () async {
      await bodyBox.add(waist);
      await milestoneBox.add(milestone);
      for (final Measurement m in <Measurement>[
        Measurement(weight: 65.0, date: DateTime(2024, 6, 1, 6, 30)),
        Measurement(
          weight: 64.5,
          date: DateTime(2024, 6, 8, 6, 0),
          note: 'After breakfast',
        ),
        Measurement(weight: 63.8, date: DateTime(2024, 6, 15, 7, 0)),
      ]) {
        await box.add(m);
      }
      prefs
        ..nightMode = 'on'
        ..palette = Palette.water
        ..unit = TraleUnit.lb
        ..todayRows = <TodayRow>[TodayRow.bmi, TodayRow.pace]
        ..userName = 'Ada'
        ..milestoneStep = MilestoneStep.small
        ..trackedParts = <BodyPart>[BodyPart.waist, BodyPart.bodyFat]
        ..userTargetWeight = 60
        ..userTargetWeightDate = DateTime(2024, 9, 1);
      final String exported = Backup.current().toJsonString();

      prefs.resetSettings();
      final Backup backup = Backup.parse(exported);
      expect(backup.measurements[1].note, 'After breakfast');
      expect(backup.settings, <String, Object>{
        'qp_nightMode': 'on',
        'qp_theme': 'water',
        'unit': 'lb',
        'todayRows': 'bmi,pace',
      });
      expect(backup.userSettings, <String, Object>{
        'userName': 'Ada',
        'userTargetWeight': 60.0,
        'userTargetWeightDate': '2024-09-01T00:00:00.000',
        'milestoneStep': 'small',
        'trackedParts': 'waist,bodyFat',
      });
      expect(backup.body.single.toJson(), waist.toJson());
      expect(backup.milestones.single.toJson(), milestone.toJson());
      await backup.restoreSettings();

      expect(backup.toJsonString(), exported);
      expect(Backup.current().toJsonString(), exported);
    });

    test('an import adds only what is new', () async {
      await MeasurementDatabase().insertMeasurementList(<Measurement>[
        Measurement(weight: 65, date: DateTime(2024, 6)),
      ]);
      await BodyDatabase().change(put: <BodyMeasurement>[waist]);
      await MilestoneDatabase().change(put: <Milestone>[milestone]);
      final String exported = Backup.current().toJsonString();
      expect(await deleteAllEntries(), isTrue);
      expect(box.isEmpty && bodyBox.isEmpty && milestoneBox.isEmpty, isTrue);
      await BodyDatabase().change(
        put: <BodyMeasurement>[
          BodyMeasurement(part: BodyPart.waist, value: 90, day: waist.day),
        ],
      );

      final FileImport import = FileImport(
        ImportFile.read(exported, extension: 'json')!,
      );
      expect((import.added, import.skipped), (2, 1));
      expect(await import.apply(restoresSettings: false), isTrue);

      expect(box.values.single.weight, 65);
      expect(bodyBox.values.single.value, 90);
      expect(milestoneBox.values.single.toJson(), milestone.toJson());
      expect(FileImport(import.file).isEmpty, isTrue);
    });

    test('a file of trale leaves alone what it knows nothing about', () async {
      await BodyDatabase().change(put: <BodyMeasurement>[waist]);
      prefs
        ..trackedParts = <BodyPart>[BodyPart.waist]
        ..milestoneStep = MilestoneStep.large
        ..userName = 'Ada';
      const String backup =
          '{"app": "trale", "version": 1, "settings": {"unit": "lb"}, '
          '"users": [{"settings": {"userHeight": 178.0}, "measurements": [{'
          '"date": "2024-06-08T06:00:00.000", "weight_kg": 64.5}]}]}';

      final FileImport import = FileImport(
        ImportFile.read(backup, extension: 'json')!,
      );
      expect(await import.apply(restoresSettings: true), isTrue);

      expect(box.values.single.weight, 64.5);
      expect(bodyBox.values.single.value, 88.5);
      expect(prefs.unit, TraleUnit.lb);
      expect(prefs.userHeight, 178);
      expect(prefs.userName, isEmpty);
      expect(prefs.trackedParts, <BodyPart>[BodyPart.waist]);
      expect(prefs.milestoneStep, MilestoneStep.large);
    });

    test('an import that fails halfway changes nothing', () async {
      await box.add(Measurement(weight: 65, date: DateTime(2024, 6)));
      await MeasurementDatabase().reinit();
      await BodyDatabase().change(put: <BodyMeasurement>[waist]);
      await MilestoneDatabase().change(put: <Milestone>[milestone]);
      final Map<String, dynamic> exported =
          jsonDecode(Backup.current().toJsonString()) as Map<String, dynamic>;
      await deleteAllEntries();
      await box.add(Measurement(weight: 70, date: DateTime(2023)));
      await MeasurementDatabase().reinit();
      final String before = Backup.current().toJsonString();
      MilestoneDatabase.testInstance = MilestoneDatabase.forTesting(
        testBox: _FullBox(),
      );

      final FileImport import = FileImport(
        ImportFile.read(jsonEncode(exported), extension: 'json')!,
      );
      expect(import.added, 3);
      expect(await import.apply(restoresSettings: true), isFalse);

      expect(Backup.current().toJsonString(), before);
      expect((box.length, bodyBox.length, milestoneBox.length), (1, 0, 0));
    });
  });
}
