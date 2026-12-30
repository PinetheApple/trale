import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/goal_plan.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/goal/milestone_texts.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/weight_texts.dart';

/// What the diary knows about the day chosen in the chart, with buttons for
/// its neighbours.
class DayReader extends StatelessWidget {
  /// Creates the texts for [day], which is within [first] and [last].
  const DayReader({
    required this.day,
    required this.first,
    required this.last,
    required this.onChanged,
    required this.onOpenDay,
    super.key,
  });

  /// The chosen day.
  final DateTime day;

  /// First day of the chart.
  final DateTime first;

  /// Last day of the chart.
  final DateTime last;

  /// Called with another day, or null to stop reading one.
  final ValueChanged<DateTime?> onChanged;

  /// Opens the diary at a day.
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final MeasurementInterpolation ip = MeasurementInterpolation();
    final double change =
        ip.interpolationForDay(last)! - ip.interpolationForDay(day)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _steps(context),
        RowGroup(
          children: <Widget>[
            AppListRow(
              title: l10n.sinceThen,
              value: notifier.changeText(change),
            ),
            for (final Milestone milestone in MilestoneDatabase().records)
              if (daysBetween(milestone.day, day) == 0)
                AppListRow(
                  title: milestone.isGoal
                      ? l10n.goalReachedTitle
                      : l10n.milestoneReached,
                  value: notifier.markText(milestone.weight),
                ),
            AppListRow(
              title: l10n.openInDiary,
              onTap: () => onOpenDay(day),
              showChevron: true,
            ),
            AppListRow(
              title: l10n.backToAllNumbers,
              onTap: () => onChanged(null),
              showChevron: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _steps(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceSm),
    child: Row(
      children: <Widget>[
        IconButton(
          onPressed: day.isAfter(first)
              ? () => onChanged(dayAfter(day, -1))
              : null,
          tooltip: context.l10n.previousDay,
          icon: const Icon(PhosphorIconsBold.caretLeft),
        ),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              _reading(context),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ),
        IconButton(
          onPressed: day.isBefore(last)
              ? () => onChanged(dayAfter(day, 1))
              : null,
          tooltip: context.l10n.nextDay,
          icon: const Icon(PhosphorIconsBold.caretRight),
        ),
      ],
    ),
  );

  String _reading(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final MeasurementInterpolation ip = MeasurementInterpolation();
    final double? planned = MeasurementStats().plannedWeightOn(day);
    final String reading;
    if (!ip.hasMeasurementOnDay(day)) {
      reading = l10n.noWeighIn;
    } else if (notifier.trendOnly) {
      reading = l10n.weighedIn;
    } else {
      reading = l10n.scaleRead(
        weight: notifier.weightText(
          ip.measurementsInRange(from: day, to: day).first,
        ),
      );
    }
    return planned == null
        ? reading
        : l10n.withPlan(reading: reading, weight: notifier.weightText(planned));
  }
}
