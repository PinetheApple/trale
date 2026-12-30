/// Changes of all that is stored about the user at once.
library;

import 'package:hive_ce/hive.dart';
import 'package:trale/core/body_database.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/box_change.dart';
import 'package:trale/core/import_file.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/preferences.dart';

List<Box<dynamic>> get _boxes => <Box<dynamic>>[
  MeasurementDatabase().box,
  BodyDatabase().box,
  MilestoneDatabase().box,
];

/// Reads everything again and works out the trend and the milestones anew.
Future<void> _reload() async {
  BodyDatabase().reload();
  MilestoneDatabase().reload();
  await MeasurementDatabase().reinit();
}

/// Deletes the entries of all kinds; false, with all of them still there, if
/// the storage reports an error.
Future<bool> deleteAllEntries() async {
  final bool isDone = await changeTogether(_boxes, () async {
    for (final Box<dynamic> box in _boxes) {
      await box.clear();
    }
  });
  MilestoneDatabase().pending = null;
  await _reload();
  return isDone;
}

/// What an import of a file adds to the stored entries.
class FileImport {
  /// Compares [file] with what is stored.
  FileImport(this.file)
    : weights = MeasurementDatabase().planImport(file.measurements),
      body = BodyDatabase().newOf(file.body),
      milestones = MilestoneDatabase().newOf(file.milestones);

  /// The file.
  final ImportFile file;

  /// The new weights, and the notes for stored ones.
  final ImportPlan weights;

  /// The new body measurements; a stored one of the same day stays.
  final List<BodyMeasurement> body;

  /// The new milestones.
  final List<Milestone> milestones;

  /// How many entries are new.
  int get added => weights.added.length + body.length + milestones.length;

  /// How many entries are there already.
  int get skipped => file.count - added - weights.notes.length;

  /// Whether the import adds nothing.
  bool get isEmpty => added == 0 && weights.notes.isEmpty;

  /// Adds what is new, and takes over the settings if asked to; false, with
  /// everything as it was, if the storage reports an error.
  Future<bool> apply({required bool restoresSettings}) async {
    final Preferences prefs = Preferences();
    final bool isDone = await changeTogether(_boxes, () async {
      await MeasurementDatabase().write(weights);
      await BodyDatabase().write(body);
      await MilestoneDatabase().write(milestones);
      if (restoresSettings) {
        await file.backup!.restoreSettings();
      }
      if (!restoresSettings || prefs.trackedParts.isEmpty) {
        prefs.trackedParts = <BodyPart>[
          ...prefs.trackedParts,
          for (final BodyMeasurement record
              in restoresSettings ? file.body : body)
            record.part,
        ];
      }
    }, settings: prefs.prefs);
    await _reload();
    return isDone;
  }
}
