import 'dart:math';

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:trale/core/date_ticks.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';
import 'package:trale/widget/ruler/vertical_ruler.dart';
import 'package:trale/widget/today/trend_chart_painter.dart';

/// The trend with its readings and its plan, ending at a ruler.
class TrendChart extends StatelessWidget {
  /// Creates the chart of [data].
  const TrendChart({
    required this.data,
    required this.grid,
    required this.summary,
    this.reading,
    super.key,
  });

  /// What the chart draws.
  final TrendChartData data;

  /// The values of the ruler.
  final RulerGrid grid;

  /// The chart in words, for screen readers.
  final String summary;

  /// The latest reading, if the ruler marks it.
  final double? reading;

  @override
  Widget build(BuildContext context) {
    final RulerStyle style = RulerStyle.of(
      context,
      label: Theme.of(context).textTheme.bodySmall!,
    );
    final EdgeInsets plotPadding = _plotPadding(style);
    final TextDirection direction = Directionality.of(context);
    return Semantics(
      label: summary,
      image: true,
      excludeSemantics: true,
      child: SizedBox(
        height: ChartLayout.height,
        child: Row(
          // The chart comes last to draw its end on top of the ruler.
          textDirection: direction == TextDirection.ltr
              ? TextDirection.rtl
              : TextDirection.ltr,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _ruler(plotPadding),
            Expanded(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _painter(context, style, plotPadding),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  EdgeInsets _plotPadding(RulerStyle style) => EdgeInsets.only(
    top: ChartLayout.topPadding,
    bottom: max(
      ChartLayout.bottomPadding,
      ChartLayout.dateGaps.above +
          style.lineHeight(style.note) +
          ChartLayout.dateGaps.below,
    ),
  );

  Widget _ruler(EdgeInsets plotPadding) => VerticalRuler(
    min: data.min,
    max: data.max,
    trend: data.trend.last,
    scale: reading,
    plan: data.plan.lastOrNull?.weight,
    grid: grid,
    semanticLabel: summary,
    plotPadding: plotPadding,
  );

  TrendChartPainter _painter(
    BuildContext context,
    RulerStyle style,
    EdgeInsets plotPadding,
  ) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String locale = Localizations.localeOf(context).toString();
    return TrendChartPainter(
      data: data,
      style: style,
      plotPadding: plotPadding,
      ticksPerStep: grid.ticksPerStep,
      colors: (
        background: colors.surface,
        grid: colors.outlineVariant,
        trend: colors.primary,
        reading: colors.outline,
        plan: colors.onSurfaceVariant,
      ),
      formatTick: (DateTick tick) => switch (tick.kind) {
        DateTickKind.day => '${tick.day.day}',
        DateTickKind.month => DateFormat.MMM(locale).format(tick.day),
        DateTickKind.year => '${tick.day.year}',
      },
    );
  }
}
