import 'package:material_ui/material_ui.dart';
import 'package:trale/core/trend_chart_data.dart';

/// Where the days and weights of a chart are in the space it paints.
@immutable
class ChartGeometry {
  /// Creates the geometry of [data] painted in [size].
  const ChartGeometry({
    required this.data,
    required this.size,
    required this.padding,
    required this.axisWidth,
    required this.isRtl,
  });

  /// What the chart draws.
  final TrendChartData data;

  /// Size of the chart, its axis included.
  final Size size;

  /// Space above and below the weights.
  final EdgeInsets padding;

  /// Width after the last day that belongs to the axis.
  final double axisWidth;

  /// Whether the days run from right to left.
  final bool isRtl;

  /// Width of all days.
  double get plotWidth => size.width - axisWidth;

  /// Width of one day.
  double get dayWidth => plotWidth / data.length;

  /// Height the weights are painted in.
  double get plotHeight => size.height - padding.vertical;

  /// Distance [x] from the first day, on the side the text direction puts it.
  double mirrored(double x) => isRtl ? size.width - x : x;

  /// Where a day is, counted from the first one.
  double x(double day) => mirrored(day * dayWidth);

  /// Where a weight is.
  double y(double weight) =>
      padding.top + (data.max - weight) / (data.max - data.min) * plotHeight;

  /// Where [point] is.
  Offset offset(ChartPoint point) => Offset(x(point.day), y(point.weight));

  /// The day closest to [dx].
  int dayAt(double dx) => ((isRtl ? size.width - dx : dx) / dayWidth)
      .round()
      .clamp(0, data.trend.length - 1);

  /// Height of one unit of weight.
  double get unitExtent => plotHeight / (data.max - data.min);
}
