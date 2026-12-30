import 'dart:async';

import 'package:trale/core/constants.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/milestone_plan.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';

/// The milestones of the goal in use: those reached and those to come.
class GoalMilestones {
  GoalMilestones._(this.journey, this._step)
    : _stored = MilestoneDatabase().since(journey.startDay);

  /// The milestones of the goal of [notifier], null without a goal to lose or
  /// gain weight or without a weight on the day it began.
  static GoalMilestones? of(TraleNotifier notifier) {
    final GoalJourney? journey = _journeyOf(notifier);
    return journey == null
        ? null
        : GoalMilestones._(
            journey,
            notifier.milestoneStep.sizeIn(notifier.unit) *
                notifier.unit.scaling,
          );
  }

  static GoalJourney? _journeyOf(TraleNotifier notifier) {
    final double? target = notifier.effectiveTargetWeight;
    final DateTime? startDay = notifier.goalStartDay;
    if (target == null ||
        startDay == null ||
        notifier.weightGoal == WeightGoal.maintain ||
        daysWithEntries(MeasurementDatabase().sortedMeasurements) <
            trendFirstDays) {
      return null;
    }
    final MeasurementInterpolation ip = MeasurementInterpolation();
    // The entry of the first day may be deleted since.
    final double? weight =
        ip.measurementForDay(startDay) ?? ip.interpolationForDay(startDay);
    return weight == null
        ? null
        : (
            startDay: startDay,
            startWeight: weight,
            target: target,
            isLosing: notifier.weightGoal == WeightGoal.lose,
          );
  }

  /// The way to the goal.
  final GoalJourney journey;

  /// Distance between two milestones in kg.
  final double _step;

  /// The stored milestones of the goal, in the order they were reached.
  final List<Milestone> _stored;

  /// The milestones reached on the way to the target in use.
  late final List<Milestone> reached = <Milestone>[
    for (final Milestone milestone in _stored)
      if (milestone.weight == journey.target ||
          !isPast(milestone.weight, journey.target, isLosing: journey.isLosing))
        milestone,
  ];

  /// The weights in kg to come, the goal last.
  late final List<double> ahead = milestonesAhead(
    journey: journey,
    last: _stored.lastOrNull?.weight,
    step: _step,
    trendAtStart: MeasurementInterpolation().interpolationForDay(
      journey.startDay,
    ),
  );

  /// What the trend reached since the last stored milestone, counted up to the
  /// last entry: the days after it are only an estimate.
  List<Milestone> newlyReached() {
    final Milestone? last = _stored.lastOrNull;
    return <Milestone>[
      for (final ReachedWeight reached in reachedMilestones(
        journey: journey,
        last: last == null ? null : (weight: last.weight, day: last.day),
        step: _step,
        trendOn: MeasurementInterpolation().interpolationForDay,
        until: MeasurementDatabase().lastDate,
      ))
        Milestone(
          weight: reached.weight,
          day: reached.day,
          startWeight: journey.startWeight,
          startDay: journey.startDay,
          isGoal: reached.weight == journey.target,
        ),
    ];
  }
}

/// Stores the milestones the trend has reached.
///
/// Only with [showsPage], for a new weight, the furthest one gets its page,
/// unless it is older than [milestonePageDays] or the trend is back behind it.
Future<void> updateMilestones({bool showsPage = false}) async {
  final MilestoneDatabase database = MilestoneDatabase()
    ..latest = const <Milestone>[];
  final GoalMilestones? milestones = GoalMilestones.of(TraleNotifier());
  final List<Milestone> reached =
      milestones?.newlyReached() ?? const <Milestone>[];
  if (reached.isEmpty || !await database.change(put: reached)) {
    return;
  }
  database.latest = reached;
  final Milestone furthest = reached.last;
  if (showsPage &&
      daysBetween(furthest.day, DateTime.now()) <= milestonePageDays &&
      isPast(
        MeasurementInterpolation().interpolationForDay(
          MeasurementDatabase().lastDate,
        )!,
        furthest.weight,
        isLosing: milestones!.journey.isLosing,
      )) {
    database.pending = furthest;
  }
}

/// Finds the milestone again whose page an earlier run left to be shown.
void restorePendingMilestone() {
  final MilestoneDatabase database = MilestoneDatabase();
  final String key = Preferences().pendingMilestone;
  database.pending ??= database.records
      .where((Milestone milestone) => database.keyOf(milestone) == key)
      .firstOrNull;
  Preferences().pendingMilestone = '';
}

/// Leaves the page of a milestone just reached for the next run.
void keepPendingMilestone() {
  final MilestoneDatabase database = MilestoneDatabase();
  Preferences().pendingMilestone = switch (database.pending) {
    final Milestone milestone => database.keyOf(milestone),
    null => '',
  };
}

/// Takes back [milestones], which a change of the entries added that was
/// undone right away, unless the trend is past them anyway.
Future<void> takeBackMilestones(List<Milestone> milestones) async {
  if (milestones.isEmpty) {
    return;
  }
  final MilestoneDatabase database = MilestoneDatabase();
  await database.change(delete: milestones);
  database.pending = null;
  await updateMilestones();
  MeasurementDatabase().fireStream();
}
