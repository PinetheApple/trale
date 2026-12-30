import 'package:flutter/foundation.dart';
import 'package:trale/core/day_store.dart';
import 'package:trale/core/iso_day.dart';
import 'package:trale/core/milestone.dart';

/// The milestones that were reached; none is ever taken away.
class MilestoneDatabase extends DayStore<Milestone> {
  /// singleton constructor
  factory MilestoneDatabase() => _instance;

  MilestoneDatabase._internal();

  /// Constructor for testing with an injected box or with records only.
  @visibleForTesting
  MilestoneDatabase.forTesting({super.testBox, super.testRecords});

  static MilestoneDatabase _instance = MilestoneDatabase._internal();

  /// Replace the singleton instance for testing.
  @visibleForTesting
  static set testInstance(MilestoneDatabase instance) => _instance = instance;

  /// Reset the singleton instance after testing.
  @visibleForTesting
  static void resetInstance() => _instance = MilestoneDatabase._internal();

  /// Name of the box.
  static const String name = 'milestones';

  /// Decimals of a weight in kg that tell two milestones apart.
  static const int _keyDecimals = 3;

  @override
  String get boxName => name;

  /// Those of one day are in the order the trend reached them.
  @override
  int compare(Milestone a, Milestone b) {
    double covered(Milestone milestone) =>
        (milestone.weight - milestone.startWeight).abs();
    final int days = a.day.compareTo(b.day);
    return days != 0 ? days : covered(a).compareTo(covered(b));
  }

  @override
  String keyOf(Milestone record) => <String>[
    isoDay(record.startDay),
    record.weight.toStringAsFixed(_keyDecimals),
  ].join(':');

  /// The milestone whose page is still to be shown.
  Milestone? pending;

  /// What the last change of the entries added.
  List<Milestone> latest = const <Milestone>[];

  /// The milestones of the goal that began on [startDay], in the order they
  /// were reached.
  List<Milestone> since(DateTime startDay) => <Milestone>[
    for (final Milestone milestone in records.reversed)
      if (isoDay(milestone.startDay) == isoDay(startDay)) milestone,
  ];
}
