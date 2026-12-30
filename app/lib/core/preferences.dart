import 'package:flutter/foundation.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trale/core/backup_interval.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/interpolation.dart';
import 'package:trale/core/language.dart';
import 'package:trale/core/milestone_plan.dart';
import 'package:trale/core/palette.dart';
import 'package:trale/core/smoothing.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/today_row.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/core/zoom_level.dart';

part 'preferences/user_prefs.dart';
part 'preferences/stats_prefs.dart';
part 'preferences/theme_prefs.dart';
part 'preferences/unit_prefs.dart';
part 'preferences/backup_prefs.dart';
part 'preferences/display_prefs.dart';
part 'preferences/reminder_prefs.dart';
part 'preferences/health_connect_prefs.dart';

/// Trale's preferences, extending [QPPreferences] with app-specific keys.
class Preferences extends QPPreferences {
  /// Singleton constructor.
  factory Preferences() => _instance;

  Preferences._internal() : super.base();

  /// Constructor for testing with a pre-configured [SharedPreferences].
  @visibleForTesting
  Preferences.forTesting(super.prefs) : super.baseForTesting();

  /// Singleton instance.
  static Preferences _instance = Preferences._internal();

  /// Replace the singleton instance for testing.
  @visibleForTesting
  static set testInstance(Preferences instance) => _instance = instance;

  /// Reset the singleton instance after testing.
  @visibleForTesting
  static void resetInstance() {
    _instance = Preferences._internal();
  }

  // ---------------------------------------------------------------------------
  // Default theme name (required by QPPreferences)
  // ---------------------------------------------------------------------------

  @override
  String get defaultThemeName => QPCustomTheme.water.name;

  /// Default colour palette. Not [defaultThemeName], which quantumphysique
  /// looks up among its own palettes.
  final Palette defaultPalette = Palette.standard;

  // ---------------------------------------------------------------------------
  // Trale-specific default values
  // ---------------------------------------------------------------------------

  /// Default for isFirstRun: only a new install asks its questions.
  final bool defaultIsFirstRun = false;

  /// Default for userName.
  final String defaultUserName = '';

  /// Default for target weight enabled.
  final bool defaultTargetWeightEnabled = false;

  /// Default for userTargetWeight in kg.
  final double? defaultUserTargetWeight = null;

  /// Default for userTargetWeightDate (not set).
  final DateTime? defaultUserTargetWeightDate = null;

  /// Default for userTargetWeightSetDate (not set).
  final DateTime? defaultUserTargetWeightSetDate = null;

  /// Default for weightGoalChangedDate (never changed).
  final DateTime? defaultWeightGoalChangedDate = null;

  /// Default for keptPlanDate: every late plan offers to move its date.
  final DateTime? defaultKeptPlanDate = null;

  /// Default weight goal.
  final WeightGoal defaultWeightGoal = WeightGoal.lose;

  /// Default distance between two milestones.
  final MilestoneStep defaultMilestoneStep = MilestoneStep.medium;

  /// Default for trackedParts: not chosen yet.
  final List<BodyPart> defaultTrackedParts = const <BodyPart>[];

  /// Default for statsRangeFrom.
  final DateTime? defaultStatsRangeFrom = null;

  /// Default for statsRangeTo.
  final DateTime? defaultStatsRangeTo = null;

  /// Default for stats use interpolation (true = interpolated, false = raw).
  final bool defaultStatsUseInterpolation = true;

  /// Default user weight in kg.
  final double defaultUserWeight = 75;

  /// Default user height in m.
  final double? defaultUserHeight = null;

  /// Default unit.
  final TraleUnit defaultUnit = TraleUnit.kg;

  /// Default height unit.
  final TraleUnitHeight defaultHeightUnit = TraleUnitHeight.metric;

  /// Default unit precision.
  final TraleUnitPrecision defaultUnitPrecision =
      TraleUnitPrecision.unitDefault;

  /// Default interpolation strength.
  final InterpolStrength defaultInterpolStrength = InterpolStrength.medium;

  /// Default for physiologicalModel: the physiological model.
  final bool defaultPhysiologicalModel = true;

  /// Default for autoStrength: the chosen strength until the automatic one
  /// has proven itself.
  final bool defaultAutoStrength = false;

  /// Default for smoothingState, nothing learned yet.
  final SmoothingState? defaultSmoothingState = null;

  /// Default for smoothingFittedDays.
  final int defaultSmoothingFittedDays = 0;

  /// Default zoom level.
  final ZoomLevel defaultZoomLevel = ZoomLevel.two;

  /// Default for animatedMeasurements: readings that hold still.
  final bool defaultAnimatedMeasurements = false;

  /// Default for expressiveShapes: plain dots.
  final bool defaultExpressiveShapes = false;

  /// Default for chartStripes.
  final bool defaultChartStripes = false;

  /// Default for scientificChart: the shaded curve.
  final bool defaultScientificChart = false;

  /// Default for trendOnly: scale readings show too.
  final bool defaultTrendOnly = false;

  /// Default rows below the chart of Today.
  final List<TodayRow> defaultTodayRows = const <TodayRow>[
    TodayRow.lastReading,
    TodayRow.pace,
    TodayRow.milestone,
  ];

  /// Default backup interval.
  final BackupInterval defaultBackupInterval = BackupInterval.monthly;

  /// Latest backup date.
  final DateTime defaultLatestBackupDate = DateTime.fromMillisecondsSinceEpoch(
    0,
  );

  /// Latest backup reminder date.
  final DateTime defaultLatestBackupReminderDate =
      DateTime.fromMillisecondsSinceEpoch(0);

  /// Default stats range.
  final StatsRange defaultStatsRange = StatsRange.all;

  /// Default for legacyReminderIdsCleared.
  final bool defaultLegacyReminderIdsCleared = false;

  /// Default for remindersPausedUntil.
  final DateTime? defaultRemindersPausedUntil = null;

  /// Default for logsFromReminder.
  final bool defaultLogsFromReminder = true;

  /// Default for hidesNumbersWhenLocked.
  final bool defaultHidesNumbersWhenLocked = true;

  /// Default for hidesWidgetNumbers.
  final bool defaultHidesWidgetNumbers = false;

  /// Default for pendingMilestone: none.
  final String defaultPendingMilestone = '';

  /// Default for measureReminderWeeks: no reminder to measure.
  final int defaultMeasureReminderWeeks = 0;

  /// Default for measureReminderSince.
  final DateTime? defaultMeasureReminderSince = null;

  /// Default for healthConnectSyncedAt.
  final DateTime? defaultHealthConnectSyncedAt = null;

  /// Default for healthConnectEnabled.
  final bool defaultHealthConnectEnabled = false;

  /// Default for healthConnectImportEnabled.
  final bool defaultHealthConnectImportEnabled = false;

  /// Default for healthConnectExportEnabled.
  final bool defaultHealthConnectExportEnabled = false;

  /// Keys of released versions without a use: the interpolation is computed on
  /// every start, and the hints that could be dismissed are gone.
  static const List<String> _removedKeys = <String>[
    'interpolation_cache',
    'showStatsHintBanner',
    'showMeasurementHintBanner',
    'showGithubStarBanner',
  ];

  // ---------------------------------------------------------------------------
  // loadDefaultSettings override
  // ---------------------------------------------------------------------------

  @override
  void loadDefaultSettings({bool override = false}) {
    final bool paletteMissing = !prefs.containsKey('qp_theme');
    final bool showChangelogMissing = !prefs.containsKey('qp_showChangelog');
    // Apply all QP-owned defaults first.
    super.loadDefaultSettings(override: override);

    // Trale-specific defaults.
    if (override || paletteMissing) {
      palette = defaultPalette;
    }
    if (override || showChangelogMissing) {
      // Quantumphysique shows it from the start; there is no news before an
      // update.
      showChangelog = false;
    }
    if (override || !prefs.containsKey('isFirstRun')) {
      isFirstRun = defaultIsFirstRun;
    }
    if (override || !prefs.containsKey('unit')) {
      unit = defaultUnit;
    }
    if (override || !prefs.containsKey('unitPrecision')) {
      unitPrecision = defaultUnitPrecision;
    }
    if (override || !prefs.containsKey('heightUnit')) {
      heightUnit = defaultHeightUnit;
    }
    if (override || !prefs.containsKey('interpolStrength')) {
      interpolStrength = defaultInterpolStrength;
    }
    if (override || !prefs.containsKey('physiologicalModel')) {
      physiologicalModel = defaultPhysiologicalModel;
    }
    if (!physiologicalModelMigrated) {
      // Released versions stored the Gaussian interpolation as everyone's
      // default, so every install moves to the new default once.
      physiologicalModel = defaultPhysiologicalModel;
      physiologicalModelMigrated = true;
    }
    if (override || !prefs.containsKey('autoStrength')) {
      autoStrength = defaultAutoStrength;
    }
    if (override) {
      smoothingState = defaultSmoothingState;
    }
    if (override || !prefs.containsKey('smoothingFittedDays')) {
      smoothingFittedDays = defaultSmoothingFittedDays;
    }
    if (override || !prefs.containsKey('userName')) {
      userName = defaultUserName;
    }
    if (override || !prefs.containsKey('targetWeightEnabled')) {
      targetWeightEnabled = defaultTargetWeightEnabled;
    }
    if (override || !prefs.containsKey('userTargetWeight')) {
      userTargetWeight = defaultUserTargetWeight;
    }
    if (override || !prefs.containsKey('userTargetWeightDate')) {
      userTargetWeightDate = defaultUserTargetWeightDate;
    }
    if (override || !prefs.containsKey('userTargetWeightSetDate')) {
      userTargetWeightSetDate = defaultUserTargetWeightSetDate;
    }
    if (override || !prefs.containsKey('keptPlanDate')) {
      keptPlanDate = defaultKeptPlanDate;
    }
    if (override || !prefs.containsKey('weightGoalChangedDate')) {
      weightGoalChangedDate = defaultWeightGoalChangedDate;
    }
    if (override || !prefs.containsKey('weightGoal')) {
      // Released versions stored only lose or gain, as the bool 'looseWeight'.
      weightGoal = !override && prefs.containsKey('looseWeight')
          ? (prefs.getBool('looseWeight')! ? WeightGoal.lose : WeightGoal.gain)
          : defaultWeightGoal;
      prefs.remove('looseWeight');
    }
    if (override || !prefs.containsKey('milestoneStep')) {
      milestoneStep = defaultMilestoneStep;
    }
    if (override || !prefs.containsKey('trackedParts')) {
      trackedParts = defaultTrackedParts;
    }
    if (override || !prefs.containsKey('userHeight')) {
      userHeight = defaultUserHeight;
    }
    if (override || !prefs.containsKey('zoomLevel')) {
      zoomLevel = defaultZoomLevel;
    }
    if (override || !prefs.containsKey('animatedMeasurements')) {
      // Released versions had one setting for the shapes and their motion.
      animatedMeasurements = !override && prefs.containsKey('expressiveShapes')
          ? expressiveShapes
          : defaultAnimatedMeasurements;
    }
    if (override || !prefs.containsKey('expressiveShapes')) {
      expressiveShapes = defaultExpressiveShapes;
    }
    if (override || !prefs.containsKey('chartStripes')) {
      chartStripes = defaultChartStripes;
    }
    if (override || !prefs.containsKey('scientificChart')) {
      scientificChart = defaultScientificChart;
    }
    if (override || !prefs.containsKey('trendOnly')) {
      trendOnly = defaultTrendOnly;
    }
    if (override || !prefs.containsKey('todayRows')) {
      todayRows = defaultTodayRows;
    }
    if (override || !prefs.containsKey('backupInterval')) {
      backupInterval = defaultBackupInterval;
    }
    if (override || !prefs.containsKey('latestBackupDate')) {
      latestBackupDate = defaultLatestBackupDate;
    }
    if (override || !prefs.containsKey('latestBackupReminderDate')) {
      latestBackupReminderDate = defaultLatestBackupReminderDate;
    }
    if (override || !prefs.containsKey('statsRange')) {
      statsRange = defaultStatsRange;
    }
    if (override || !prefs.containsKey('statsRangeFrom')) {
      statsRangeFrom = defaultStatsRangeFrom;
    }
    if (override || !prefs.containsKey('statsRangeTo')) {
      statsRangeTo = defaultStatsRangeTo;
    }
    if (override || !prefs.containsKey('statsUseInterpolation')) {
      statsUseInterpolation = defaultStatsUseInterpolation;
    }
    if (override || !prefs.containsKey('legacyReminderIdsCleared')) {
      legacyReminderIdsCleared = defaultLegacyReminderIdsCleared;
    }
    if (override || !prefs.containsKey('healthConnectEnabled')) {
      healthConnectEnabled = defaultHealthConnectEnabled;
    }
    if (override || !prefs.containsKey('healthConnectImportEnabled')) {
      healthConnectImportEnabled = defaultHealthConnectImportEnabled;
    }
    if (override || !prefs.containsKey('healthConnectExportEnabled')) {
      healthConnectExportEnabled = defaultHealthConnectExportEnabled;
    }
    if (override || !prefs.containsKey('remindersPausedUntil')) {
      remindersPausedUntil = defaultRemindersPausedUntil;
    }
    if (override || !prefs.containsKey('logsFromReminder')) {
      logsFromReminder = defaultLogsFromReminder;
    }
    if (override || !prefs.containsKey('hidesNumbersWhenLocked')) {
      hidesNumbersWhenLocked = defaultHidesNumbersWhenLocked;
    }
    if (override || !prefs.containsKey('hidesWidgetNumbers')) {
      hidesWidgetNumbers = defaultHidesWidgetNumbers;
    }
    if (override || !prefs.containsKey('pendingMilestone')) {
      pendingMilestone = defaultPendingMilestone;
    }
    if (override || !prefs.containsKey('measureReminderWeeks')) {
      measureReminderWeeks = defaultMeasureReminderWeeks;
    }
    if (override || !prefs.containsKey('measureReminderSince')) {
      measureReminderSince = defaultMeasureReminderSince;
    }
    if (override || !prefs.containsKey('healthConnectSyncedAt')) {
      healthConnectSyncedAt = defaultHealthConnectSyncedAt;
    }
    _removedKeys.forEach(prefs.remove);
  }

  // ---------------------------------------------------------------------------
  // Backup
  // ---------------------------------------------------------------------------

  @override
  Map<String, QPBackupSetting<Object>> get backupSettings =>
      <String, QPBackupSetting<Object>>{
        ...super.backupSettings,
        'qp_theme': QPBackupSetting<String>(
          defaultPalette.name,
          isValid: (String value) => value.toPalette() != null,
        ),
        'unit': QPBackupSetting<String>(
          defaultUnit.name,
          isValid: (String value) => value.toTraleUnit() != null,
        ),
        'unitPrecision': QPBackupSetting<String>(
          defaultUnitPrecision.name,
          isValid: (String value) => value.toTraleUnitPrecision() != null,
        ),
        'heightUnit': QPBackupSetting<String>(
          defaultHeightUnit.name,
          isValid: (String value) => value.toTraleUnitHeight() != null,
        ),
        'interpolStrength': QPBackupSetting<String>(
          defaultInterpolStrength.name,
          isValid: (String value) => value.toInterpolStrength() != null,
        ),
        'physiologicalModel': QPBackupSetting<bool>(defaultPhysiologicalModel),
        'autoStrength': QPBackupSetting<bool>(defaultAutoStrength),
        'statsUseInterpolation': QPBackupSetting<bool>(
          defaultStatsUseInterpolation,
        ),
        'chartStripes': QPBackupSetting<bool>(defaultChartStripes),
        'scientificChart': QPBackupSetting<bool>(defaultScientificChart),
        'backupInterval': QPBackupSetting<String>(
          defaultBackupInterval.name,
          isValid: (String value) => value.toBackupInterval() != null,
        ),
        'animatedMeasurements': QPBackupSetting<bool>(
          defaultAnimatedMeasurements,
        ),
        'expressiveShapes': QPBackupSetting<bool>(defaultExpressiveShapes),
        'trendOnly': QPBackupSetting<bool>(defaultTrendOnly),
        'todayRows': QPBackupSetting<String>(
          encodeTodayRows(defaultTodayRows),
          isValid: isTodayRows,
        ),
      };

  /// Settings of the user a backup restores, by preference key.
  Map<String, QPBackupSetting<Object>>
  get userBackupSettings => <String, QPBackupSetting<Object>>{
    'userName': QPBackupSetting<String>(defaultUserName),
    'userHeight': QPBackupSetting<double>(defaultUserHeight ?? -1),
    'targetWeightEnabled': QPBackupSetting<bool>(defaultTargetWeightEnabled),
    'userTargetWeight': QPBackupSetting<double>(defaultUserTargetWeight ?? -1),
    'userTargetWeightDate': QPBackupSetting<String>(
      (defaultUserTargetWeightDate ?? DateTime.fromMillisecondsSinceEpoch(0))
          .toIso8601String(),
      isValid: _isStoredDate,
    ),
    'userTargetWeightSetDate': QPBackupSetting<String>(
      (defaultUserTargetWeightSetDate ?? DateTime.fromMillisecondsSinceEpoch(0))
          .toIso8601String(),
      isValid: _isStoredDate,
    ),
    'weightGoalChangedDate': QPBackupSetting<String>(
      (defaultWeightGoalChangedDate ?? DateTime.fromMillisecondsSinceEpoch(0))
          .toIso8601String(),
      isValid: _isStoredDate,
    ),
    'weightGoal': QPBackupSetting<String>(
      defaultWeightGoal.name,
      isValid: (String value) => value.toWeightGoal() != null,
    ),
    'milestoneStep': QPBackupSetting<String>(
      defaultMilestoneStep.name,
      isValid: MilestoneStep.values.asNameMap().containsKey,
    ),
    'trackedParts': QPBackupSetting<String>(
      encodeBodyParts(defaultTrackedParts),
      isValid: isBodyParts,
    ),
  };

  /// Whether the target date getters can read [value].
  static bool _isStoredDate(String value) =>
      value.isEmpty || DateTime.tryParse(value) != null;
}
