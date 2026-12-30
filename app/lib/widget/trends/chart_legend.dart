import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/theme/app_layout.dart';

/// Names the lines and dots of the chart; its button starts reading a day.
class ChartLegend extends StatelessWidget {
  /// Creates the legend of [data].
  const ChartLegend({required this.data, required this.onReadDay, super.key});

  /// What the chart draws.
  final TrendChartData data;

  /// Chooses a day without touching the chart.
  final VoidCallback onReadDay;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppLayout.spaceLg,
        end: AppLayout.spaceMd,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Wrap(
              spacing: AppLayout.spaceLg,
              children: <Widget>[
                _entry(context, l10n.rulerTrend, _bar(colors.primary)),
                if (data.readings.isNotEmpty)
                  _entry(context, l10n.rulerScale, _dot(colors.outline)),
                if (data.plan.isNotEmpty)
                  _entry(context, l10n.rulerPlan, _dashes(colors)),
              ],
            ),
          ),
          IconButton(
            onPressed: onReadDay,
            tooltip: l10n.readDay,
            icon: const Icon(PhosphorIconsRegular.crosshairSimple),
          ),
        ],
      ),
    );
  }

  Widget _entry(BuildContext context, String name, Widget mark) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppLayout.spaceSm,
    children: <Widget>[
      mark,
      Text(
        name,
        style: Theme.of(context).textTheme.bodyMedium!.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );

  Widget _bar(Color color) => DecoratedBox(
    decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
    child: SizedBox.fromSize(size: ChartLayout.legendMark),
  );

  Widget _dot(Color color) => DecoratedBox(
    decoration: ShapeDecoration(color: color, shape: const CircleBorder()),
    child: const SizedBox.square(dimension: 2 * ChartLayout.readingRadius),
  );

  Widget _dashes(ColorScheme colors) => Row(
    spacing: ChartLayout.planDash.gap,
    children: <Widget>[
      for (int dash = 0; dash < 2; dash++)
        ColoredBox(
          color: colors.onSurfaceVariant,
          child: SizedBox(
            width: ChartLayout.planDash.length,
            height: ChartLayout.planWidth,
          ),
        ),
    ],
  );
}
