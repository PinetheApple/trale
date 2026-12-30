import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart'
    show
        QPCapExtension,
        QPReminderStateExtension,
        QPThemeStateExtension,
        QPUiStateExtension;
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/pages/settings_appearance.dart';
import 'package:trale/pages/settings_overview.dart';
import 'package:trale/pages/settings_trend.dart';
import 'package:trale/pages/settings_units.dart';
import 'package:trale/widget/weight_texts.dart';

/// What the settings are set to, in a few words each.
class SettingValues {
  /// Creates the texts for the settings of [notifier].
  const SettingValues({
    required this.l10n,
    required this.notifier,
    required this.context,
  });

  /// Strings of the app.
  final AppLocalizations l10n;

  /// The settings.
  final TraleNotifier notifier;

  /// Where the texts show, for the formats of dates and times.
  final BuildContext context;

  /// The value of [section], null for one without.
  String? of(SettingsSection section) => switch (section) {
    SettingsSection.profile => _profile(),
    SettingsSection.goal => _goal(),
    SettingsSection.reminders => _reminders(),
    SettingsSection.trend => smoothingName(l10n, notifier),
    SettingsSection.today => l10n.rowCount(count: notifier.todayRows.length),
    SettingsSection.units => <String>[
      notifier.unit.name,
      heightUnitName(l10n, notifier.heightUnit),
    ].join(', '),
    SettingsSection.appearance => themeModeName(l10n, notifier.themeMode),
    SettingsSection.language => notifier.language.languageLong(
      l10n.sameAsPhone,
    ),
    SettingsSection.backup => _date(notifier.latestBackupDate),
    SettingsSection.healthConnect =>
      notifier.healthConnectEnabled ? l10n.valueOn : l10n.valueOff,
    SettingsSection.faq || SettingsSection.about => null,
  };

  String _date(DateTime? date) =>
      date == null ? l10n.never.inCaps : DateWords.of(context).day(date);

  String _profile() {
    final double? height = notifier.userHeight;
    final List<String> values = <String>[
      if (notifier.userName.isNotEmpty) notifier.userName,
      if (height != null) notifier.heightText(height),
    ];
    return values.isEmpty ? l10n.notSet : values.join(', ');
  }

  String _goal() {
    final double? target = notifier.effectiveTargetWeight;
    if (target == null) {
      return l10n.notSet;
    }
    if (notifier.weightGoal == WeightGoal.maintain) {
      return notifier.rangeText(l10n, notifier.effectiveTargetRange!);
    }
    final String weight = notifier.weightText(target, trailingZeros: false);
    final DateTime? date = notifier.effectiveTargetWeightDate;
    return date == null
        ? weight
        : l10n.goalBy(weight: weight, day: DateWords.of(context).day(date));
  }

  String _reminders() {
    final int weeks = notifier.measureReminderWeeks;
    if (!notifier.reminderEnabled && weeks == 0) {
      return l10n.valueOff;
    }
    if (notifier.remindersPausedUntil case final DateTime day) {
      return l10n.pausedUntil(day: DateWords.of(context).day(day));
    }
    if (!notifier.reminderEnabled) {
      return l10n.everyWeeks(count: weeks);
    }
    return l10n.reminderSummary(
      count: notifier.reminderDays.length,
      time: notifier.reminderTime.format(context),
    );
  }
}
