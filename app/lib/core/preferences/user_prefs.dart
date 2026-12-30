part of '../preferences.dart';

/// Extension grouping user_prefs settings on [Preferences].
extension UserPrefsExtension on Preferences {
  /// Whether the questions of the first run are still to be answered.
  bool get isFirstRun => prefs.getBool('isFirstRun')!;

  /// Sets whether the questions of the first run are still to be answered.
  set isFirstRun(bool value) => prefs.setBool('isFirstRun', value);

  /// set user name
  set userName(String name) => prefs.setString('userName', name);

  /// get user name
  String get userName => prefs.getString('userName')!;

  /// set user height in cm
  set userHeight(double? height) {
    assert(
      height == null || (height.isFinite && height > 0),
      'userHeight must be null or a positive finite number',
    );
    prefs.setDouble('userHeight', height ?? -1);
  }

  /// get user height in cm
  double? get userHeight => prefs.getDouble('userHeight')! > 0
      ? prefs.getDouble('userHeight')!
      : null;

  /// Get target weight enabled
  bool get targetWeightEnabled => prefs.getBool('targetWeightEnabled')!;

  /// Set target weight enabled
  set targetWeightEnabled(bool enabled) =>
      prefs.setBool('targetWeightEnabled', enabled);

  /// set user target weight
  set userTargetWeight(double? weight) {
    assert(
      weight == null || (weight.isFinite && weight > 0),
      'userTargetWeight must be null or a positive finite number',
    );
    prefs.setDouble('userTargetWeight', weight ?? -1);
  }

  /// get user target weight
  double? get userTargetWeight => prefs.getDouble('userTargetWeight')! > 0
      ? prefs.getDouble('userTargetWeight')!
      : null;

  /// Get the weight goal
  WeightGoal get weightGoal => prefs.getString('weightGoal')!.toWeightGoal()!;

  /// Set the weight goal
  set weightGoal(WeightGoal goal) => prefs.setString('weightGoal', goal.name);

  /// Distance between two milestones.
  MilestoneStep get milestoneStep =>
      MilestoneStep.values.byName(prefs.getString('milestoneStep')!);

  /// Sets the distance between two milestones.
  set milestoneStep(MilestoneStep step) =>
      prefs.setString('milestoneStep', step.name);

  /// The key of a milestone whose page is still to be shown, reached while the
  /// app was closed; empty without one.
  String get pendingMilestone => prefs.getString('pendingMilestone')!;

  /// Sets the milestone whose page is still to be shown.
  set pendingMilestone(String key) => prefs.setString('pendingMilestone', key);

  /// The measurements the user wants to log, none before the first choice.
  List<BodyPart> get trackedParts =>
      decodeBodyParts(prefs.getString('trackedParts')!);

  /// Sets the measurements the user wants to log.
  set trackedParts(List<BodyPart> parts) =>
      prefs.setString('trackedParts', encodeBodyParts(parts));

  /// set user target weight date (when to reach target)
  set userTargetWeightDate(DateTime? date) => prefs.setString(
    'userTargetWeightDate',
    (date ?? DateTime.fromMillisecondsSinceEpoch(0)).toIso8601String(),
  );

  /// get user target weight date
  DateTime? get userTargetWeightDate {
    final String raw = prefs.getString('userTargetWeightDate') ?? '';
    if (raw.isEmpty) {
      return null;
    }
    final DateTime parsed = DateTime.parse(raw);
    return parsed.millisecondsSinceEpoch == 0 ? null : parsed;
  }

  /// set date when user set the target weight
  set userTargetWeightSetDate(DateTime? date) => prefs.setString(
    'userTargetWeightSetDate',
    (date ?? DateTime.fromMillisecondsSinceEpoch(0)).toIso8601String(),
  );

  /// get date when user set the target weight
  DateTime? get userTargetWeightSetDate {
    final String raw = prefs.getString('userTargetWeightSetDate') ?? '';
    if (raw.isEmpty) {
      return null;
    }
    final DateTime parsed = DateTime.parse(raw);
    return parsed.millisecondsSinceEpoch == 0 ? null : parsed;
  }

  /// The target date the user keeps although the pace does not reach it.
  DateTime? get keptPlanDate =>
      DateTime.tryParse(prefs.getString('keptPlanDate')!);

  /// Sets the target date the user keeps.
  set keptPlanDate(DateTime? date) =>
      prefs.setString('keptPlanDate', date?.toIso8601String() ?? '');

  /// set when the target weight or the goal last changed
  set weightGoalChangedDate(DateTime? date) => prefs.setString(
    'weightGoalChangedDate',
    (date ?? DateTime.fromMillisecondsSinceEpoch(0)).toIso8601String(),
  );

  /// When the target weight or the goal last changed.
  DateTime? get weightGoalChangedDate {
    final String raw = prefs.getString('weightGoalChangedDate') ?? '';
    if (raw.isEmpty) {
      return null;
    }
    final DateTime parsed = DateTime.parse(raw);
    return parsed.millisecondsSinceEpoch == 0 ? null : parsed;
  }
}
