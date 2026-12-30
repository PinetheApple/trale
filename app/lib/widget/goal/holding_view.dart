import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/goal/labelled_number.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/ruler/range_ruler.dart';
import 'package:trale/widget/today/sentence_text.dart';
import 'package:trale/widget/trends/forecast_text.dart';
import 'package:trale/widget/weight_texts.dart';

/// The goal to hold a weight: where the trend is in its range.
class HoldingView extends StatelessWidget {
  /// Creates the view of [summary], which has a weight.
  const HoldingView({required this.summary, super.key});

  /// What Today shows.
  final TodaySummary summary;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final TargetRange range = notifier.effectiveTargetRange!;
    final double scaling = notifier.unit.scaling;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LabelledNumber(
          label: l10n.holdSummary(
            weight: notifier.weightText(
              notifier.effectiveTargetWeight!,
              trailingZeros: false,
            ),
          ),
          value: notifier.weightText(summary.weight!, showUnit: false),
          unit: notifier.unit.name,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppLayout.spaceLg,
            vertical: AppLayout.spaceMd,
          ),
          child: RangeRuler(
            value: summary.weight! / scaling,
            lower: range.lower / scaling,
            upper: range.upper / scaling,
            grid: notifier.rulerGrid,
            semanticLabel: notifier.rangeText(l10n, range),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
          child: Text(
            summary.sentence!.text(l10n, notifier),
            style: Theme.of(context).textTheme.sentence,
          ),
        ),
        const SizedBox(height: AppLayout.spaceSm),
        if (summary.state == TodayState.current)
          _outlook(context, isInside: range.contains(summary.weight!)),
      ],
    );
  }

  Widget _outlook(BuildContext context, {required bool isInside}) {
    final AppLocalizations l10n = context.l10n;
    final TargetRange range = Provider.of<TraleNotifier>(
      context,
    ).effectiveTargetRange!;
    final MeasurementStats stats = MeasurementStats();
    return RowGroup(
      children: <Widget>[
        if (isInside)
          AppListRow(
            title: l10n.daysInRange,
            value: '${stats.daysInTargetRange(range)}',
          )
        else
          AppListRow(
            title: l10n.backInRange,
            value: stats.forecastTo(range)!.text(l10n, DateWords.of(context)),
          ),
      ],
    );
  }
}
