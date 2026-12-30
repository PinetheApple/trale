import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/today_row.dart';

/// Names a row of Today.
extension TodayRowName on TodayRow {
  /// What the row shows.
  String title(AppLocalizations l10n) => switch (this) {
    TodayRow.lastReading => l10n.lastReading,
    TodayRow.pace => l10n.pace,
    TodayRow.milestone => l10n.nextMilestoneRow,
    TodayRow.goal => l10n.goal,
    TodayRow.plan => l10n.comparedWithPlan,
    TodayRow.goalDate => l10n.goalDate,
    TodayRow.monthChange => l10n.lastThirtyDays,
    TodayRow.energyBalance => l10n.energyBalance,
    TodayRow.bmi => l10n.bmi,
    TodayRow.waist => l10n.bodyPart(part: BodyPart.waist.name),
    TodayRow.extremes => l10n.highestAndLowest,
  };
}
