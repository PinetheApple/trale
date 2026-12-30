import 'dart:math';
import 'dart:ui' show PathMetric, PointMode;

import 'package:material_ui/material_ui.dart';
import 'package:trale/core/date_ticks.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';
import 'package:trale/widget/ruler/vertical_ruler_layout.dart';

/// Colours of the chart of the trend.
typedef TrendChartColors = ({
  Color background,
  Color grid,
  Color trend,
  Color reading,
  Color plan,
});

/// Draws the trend up to the end edge, where the ruler begins.
class TrendChartPainter extends CustomPainter {
  /// Creates the painter.
  TrendChartPainter({
    required this.data,
    required this.colors,
    required this.style,
    required this.plotPadding,
    required this.ticksPerStep,
    required this.formatTick,
  });

  /// What to draw.
  final TrendChartData data;

  /// The colours.
  final TrendChartColors colors;

  /// The text style of the dates, as on the ruler.
  final RulerStyle style;

  /// Space above and below the weights.
  final EdgeInsets plotPadding;

  /// Ticks between two whole weights on the ruler, for the same grid lines.
  final int ticksPerStep;

  /// Writes a date of the time axis.
  final String Function(DateTick tick) formatTick;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      // A reading at the edge of the ruler shows in full.
      ..clipRect(
        const EdgeInsets.symmetric(
          horizontal: ChartLayout.readingRadius,
        ).inflateRect(Offset.zero & size),
      );
    _paintGrid(canvas, size);
    _paintDates(canvas, size);
    _paintPlan(canvas, size);
    _paintReadings(canvas, size);
    _paintTrend(canvas, size);
    canvas.restore();
    // On the edge of the ruler, so outside the clip.
    _paintEnd(canvas, size);
  }

  double _x(double day, Size size) {
    final double x = day / data.length * size.width;
    return style.isRtl ? size.width - x : x;
  }

  double _y(double weight, Size size) {
    final Rect plot = plotPadding.deflateRect(Offset.zero & size);
    return plot.top + (data.max - weight) / (data.max - data.min) * plot.height;
  }

  Offset _offset(ChartPoint point, Size size) =>
      Offset(_x(point.day, size), _y(point.weight, size));

  void _paintGrid(Canvas canvas, Size size) {
    final RulerScale scale = RulerScale.fitting(
      unitExtent: _y(0, size) - _y(1, size),
      ticksPerStep: ticksPerStep,
      minSpacing: RulerLayout.verticalMinTickSpacing,
    );
    final Paint paint = Paint()
      ..color = colors.grid
      ..strokeWidth = AppLayout.hairline;
    for (final int mark in rulerMarks(
      min: data.min,
      max: data.max,
      step: scale.major,
    )) {
      final double y = _y(mark / RulerScale.hundredths, size);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _paintDates(Canvas canvas, Size size) {
    final double top =
        size.height - plotPadding.bottom + ChartLayout.dateGaps.above;
    final double room = style.textScaler.scale(ChartLayout.minDateWidth);
    for (final DateTick tick in dateTicks(
      data.start,
      data.end,
      maxTicks: max(1, size.width ~/ room),
    )) {
      final TextPainter label = style.layOut(formatTick(tick), style.note);
      final double x = _x(
        tick.day.difference(data.start).inHours / Duration.hoursPerDay,
        size,
      );
      final double left = x - label.width / 2;
      if (left >= 0 && left + label.width <= size.width) {
        label.paint(canvas, Offset(left, top));
      }
      label.dispose();
    }
  }

  void _paintPlan(Canvas canvas, Size size) {
    if (data.plan.length < 2) {
      return;
    }
    final Path line = Path()
      ..addPolygon(<Offset>[
        for (final ChartPoint point in data.plan) _offset(point, size),
      ], false);
    final Paint paint = Paint()
      ..color = colors.plan
      ..style = PaintingStyle.stroke
      ..strokeWidth = ChartLayout.planWidth;
    const ({double length, double gap}) dash = ChartLayout.planDash;
    for (final PathMetric metric in line.computeMetrics()) {
      for (double at = 0; at < metric.length; at += dash.length + dash.gap) {
        canvas.drawPath(metric.extractPath(at, at + dash.length), paint);
      }
    }
  }

  void _paintReadings(Canvas canvas, Size size) {
    final bool isDense = size.width / data.length < ChartLayout.denseDayWidth;
    final double radius = isDense
        ? ChartLayout.denseReadingRadius
        : ChartLayout.readingRadius;
    canvas.drawPoints(
      PointMode.points,
      <Offset>[
        for (final ChartPoint point in data.readings) _offset(point, size),
      ],
      Paint()
        ..color = colors.reading.withValues(alpha: ChartLayout.readingOpacity)
        ..strokeWidth = 2 * radius
        ..strokeCap = StrokeCap.round,
    );
  }

  /// The days of the trend that are drawn: one per pixel is all that shows.
  List<Offset> _trendPoints(Size size) {
    final int last = data.trend.length - 1;
    final int step = max(1, (last / max(1, size.width)).ceil());
    return <Offset>[
      for (int day = 0; day < last; day += step)
        Offset(_x(day.toDouble(), size), _y(data.trend[day], size)),
      _end(size),
    ];
  }

  Offset _end(Size size) =>
      Offset(_x(data.length.toDouble(), size), _y(data.trend.last, size));

  void _paintTrend(Canvas canvas, Size size) {
    final List<Offset> points = _trendPoints(size);
    final Path path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i + 1 < points.length; i++) {
      // A Catmull-Rom curve, so that few days do not make corners.
      final Offset from = points[i];
      final Offset to = points[i + 1];
      final Offset out = from + (to - points[max(0, i - 1)]) / 6;
      final Offset into =
          to - (points[min(points.length - 1, i + 2)] - from) / 6;
      path.cubicTo(out.dx, out.dy, into.dx, into.dy, to.dx, to.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = colors.trend
        ..style = PaintingStyle.stroke
        ..strokeWidth = ChartLayout.trendWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintEnd(Canvas canvas, Size size) {
    const ({double radius, double ring}) end = ChartLayout.trendEnd;
    canvas
      ..drawCircle(
        _end(size),
        end.radius + end.ring / 2,
        Paint()..color = colors.background,
      )
      ..drawCircle(
        _end(size),
        end.radius - end.ring / 2,
        Paint()..color = colors.trend,
      );
  }

  @override
  bool shouldRepaint(TrendChartPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.colors != colors ||
      oldDelegate.style != style ||
      oldDelegate.plotPadding != plotPadding ||
      oldDelegate.ticksPerStep != ticksPerStep;
}
