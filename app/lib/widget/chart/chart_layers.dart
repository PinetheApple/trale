import 'dart:math';

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_ticks.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/chart/chart_readings.dart';
import 'package:trale/widget/chart/trend_chart_painter.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';
import 'package:trale/widget/weight_texts.dart';

/// Space above and below the weights, with room for the dates.
EdgeInsets chartPadding(RulerStyle style) => EdgeInsets.only(
  top: ChartLayout.topPadding,
  bottom: max(
    ChartLayout.bottomPadding,
    ChartLayout.dateGaps.above +
        style.lineHeight(style.note) +
        ChartLayout.dateGaps.below,
  ),
);

/// The layers of a chart: what is behind, the readings and the trend.
class ChartLayers extends StatelessWidget {
  /// Creates the layers of [data].
  const ChartLayers({
    required this.data,
    this.axisWidth = 0,
    this.selectedDay,
    super.key,
  });

  /// What to draw.
  final TrendChartData data;

  /// Width of the numbers beside the grid, zero where a ruler has them.
  final double axisWidth;

  /// The day to mark instead of the last one, counted from the first.
  final int? selectedDay;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final ChartLook look = chartLook(context, data, axisWidth: axisWidth);
    return RepaintBoundary(
      child: CustomPaint(
        painter: ChartBackgroundPainter(look),
        foregroundPainter: ChartTrendPainter(look, selectedDay: selectedDay),
        child: ChartReadings(
          look: look,
          isAnimated: notifier.animatedMeasurements,
          hasShapes: notifier.expressiveShapes,
        ),
      ),
    );
  }
}

/// How a chart of [data] looks with the settings and the theme of [context].
ChartLook chartLook(
  BuildContext context,
  TrendChartData data, {
  required double axisWidth,
}) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
  final ColorScheme colors = Theme.of(context).colorScheme;
  final String locale = Localizations.localeOf(context).toString();
  final RulerStyle style = RulerStyle.of(
    context,
    label: Theme.of(context).textTheme.bodySmall!,
  );
  return ChartLook(
    data: data,
    style: style,
    padding: chartPadding(style),
    axisWidth: axisWidth,
    ticksPerStep: notifier.rulerGrid.ticksPerStep,
    hasStripes: notifier.chartStripes,
    colors: (
      background: colors.surface,
      grid: colors.outlineVariant,
      trend: colors.primary,
      reading: colors.outline,
      plan: colors.onSurfaceVariant,
      band: colors.primaryContainer.withValues(alpha: ChartLayout.bandOpacity),
      selection: colors.onSurface,
    ),
    formatTick: (DateTick tick) => switch (tick.kind) {
      DateTickKind.day => '${tick.day.day}',
      DateTickKind.month => DateFormat.MMM(locale).format(tick.day),
      DateTickKind.year => '${tick.day.year}',
    },
  );
}

/// Width of the numbers beside the grid of [data].
double chartAxisWidth(RulerStyle style, TrendChartData data) {
  double widest = 0;
  for (final double weight in <double>[data.min, data.max]) {
    final TextPainter label = style.layOut(
      weight.toStringAsFixed(1),
      style.note,
    );
    widest = max(widest, label.width);
    label.dispose();
  }
  return ChartLayout.axisInset +
      ChartLayout.axisGap +
      widest +
      AppLayout.spaceMd;
}
