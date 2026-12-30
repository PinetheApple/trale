import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';
import 'package:trale/core/date_ticks.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/chart/chart_geometry.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';
import 'package:trale/widget/ruler/vertical_ruler_layout.dart';

/// Colours of the chart of the trend.
typedef TrendChartColors = ({
  Color background,
  Color grid,
  Color trend,
  Color reading,
  Color plan,
  Color band,
  Color selection,
});

/// What the painters of a chart share.
@immutable
class ChartLook {
  /// Creates the look of [data].
  const ChartLook({
    required this.data,
    required this.colors,
    required this.style,
    required this.padding,
    required this.axisWidth,
    required this.ticksPerStep,
    required this.hasStripes,
    required this.formatTick,
  });

  /// What to draw.
  final TrendChartData data;

  /// The colours.
  final TrendChartColors colors;

  /// The text style of the dates and numbers, as on the rulers.
  final RulerStyle style;

  /// Space above and below the weights.
  final EdgeInsets padding;

  /// Width of the numbers beside the grid, zero where a ruler has them.
  final double axisWidth;

  /// Ticks between two whole weights on the ruler, for the same grid lines.
  final int ticksPerStep;

  /// Whether every other space between two grid lines is filled.
  final bool hasStripes;

  /// Writes a date of the time axis.
  final String Function(DateTick tick) formatTick;

  /// The positions in [size].
  ChartGeometry geometry(Size size) => ChartGeometry(
    data: data,
    size: size,
    padding: padding,
    axisWidth: axisWidth,
    isRtl: style.isRtl,
  );

  /// Distances of grid lines with numbers, in hundredths.
  static const List<int> _axisSteps = <int>[
    20,
    50,
    100,
    200,
    500,
    1000,
    2000,
    5000,
  ];

  /// Distance of the grid lines in hundredths, where a unit of weight takes
  /// [unitExtent].
  int gridStep(double unitExtent) => axisWidth == 0
      ? RulerScale.fitting(
          unitExtent: unitExtent,
          ticksPerStep: ticksPerStep,
          minSpacing: RulerLayout.verticalMinTickSpacing,
        ).major
      : _axisSteps.firstWhere(
          (int step) =>
              step / RulerScale.hundredths * unitExtent >=
              ChartLayout.minAxisSpacing,
          orElse: () => _axisSteps.last,
        );

  @override
  bool operator ==(Object other) =>
      other is ChartLook &&
      other.data == data &&
      other.colors == colors &&
      other.style == style &&
      other.padding == padding &&
      other.axisWidth == axisWidth &&
      other.ticksPerStep == ticksPerStep &&
      other.hasStripes == hasStripes;

  @override
  int get hashCode => Object.hash(
    data,
    colors,
    style,
    padding,
    axisWidth,
    ticksPerStep,
    hasStripes,
  );
}

/// Limits painting to the days; a reading at their edge shows in full.
void clipToDays(Canvas canvas, ChartGeometry geometry) => canvas.clipRect(
  Rect.fromPoints(
    Offset(geometry.mirrored(-ChartLayout.readingRadius), 0),
    Offset(
      geometry.mirrored(geometry.plotWidth + ChartLayout.readingRadius),
      geometry.size.height,
    ),
  ),
);

/// Draws what is behind the trend: the grid, the dates, the range of the
/// readings and the plan.
class ChartBackgroundPainter extends CustomPainter {
  /// Creates the painter.
  const ChartBackgroundPainter(this.look);

  /// What to draw and how.
  final ChartLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final ChartGeometry geometry = look.geometry(size);
    _paintGrid(canvas, geometry);
    _paintDates(canvas, geometry);
    canvas.save();
    clipToDays(canvas, geometry);
    _paintBand(canvas, geometry);
    _paintPlan(canvas, geometry);
    canvas.restore();
  }

  void _paintGrid(Canvas canvas, ChartGeometry geometry) {
    final int step = look.gridStep(geometry.unitExtent);
    final double end = look.axisWidth == 0
        ? geometry.plotWidth
        : geometry.plotWidth + ChartLayout.axisInset;
    final Paint line = Paint()
      ..color = look.colors.grid
      ..strokeWidth = AppLayout.hairline;
    final Paint stripe = Paint()
      ..color = look.colors.grid.withValues(alpha: ChartLayout.stripeOpacity);
    double yOf(int mark) => geometry.y(mark / RulerScale.hundredths);
    for (final int mark in rulerMarks(
      min: look.data.min,
      max: look.data.max,
      step: step,
    )) {
      if (look.hasStripes && (mark ~/ step).isOdd) {
        canvas.drawRect(
          Rect.fromPoints(
            Offset(geometry.mirrored(0), yOf(mark)),
            Offset(geometry.mirrored(end), max(0, yOf(mark + step))),
          ),
          stripe,
        );
      }
      canvas.drawLine(
        Offset(geometry.mirrored(0), yOf(mark)),
        Offset(geometry.mirrored(end), yOf(mark)),
        line,
      );
      if (look.axisWidth > 0) {
        _paintNumber(canvas, geometry, mark, step, end + ChartLayout.axisGap);
      }
    }
  }

  void _paintNumber(
    Canvas canvas,
    ChartGeometry geometry,
    int mark,
    int step,
    double start,
  ) {
    final TextPainter label = look.style.layOut(
      (mark / RulerScale.hundredths).toStringAsFixed(
        step % RulerScale.hundredths == 0 ? 0 : 1,
      ),
      look.style.note,
    );
    final double x = geometry.mirrored(start);
    label
      ..paint(
        canvas,
        Offset(
          geometry.isRtl ? x - label.width : x,
          geometry.y(mark / RulerScale.hundredths) - label.height / 2,
        ),
      )
      ..dispose();
  }

  void _paintDates(Canvas canvas, ChartGeometry geometry) {
    final double top =
        geometry.size.height - look.padding.bottom + ChartLayout.dateGaps.above;
    final double room = look.style.textScaler.scale(ChartLayout.minDateWidth);
    for (final DateTick tick in dateTicks(
      look.data.start,
      look.data.end,
      maxTicks: max(1, geometry.plotWidth ~/ room),
    )) {
      final TextPainter label = look.style.layOut(
        look.formatTick(tick),
        look.style.note,
      );
      final double left =
          geometry.x(
            tick.day.difference(look.data.start).inHours / Duration.hoursPerDay,
          ) -
          label.width / 2;
      if (left >= 0 && left + label.width <= geometry.size.width) {
        label.paint(canvas, Offset(left, top));
      }
      label.dispose();
    }
  }

  void _paintBand(Canvas canvas, ChartGeometry geometry) {
    final List<ChartBand> band = look.data.band;
    if (band.isEmpty) {
      return;
    }
    final int step = _dayStep(geometry);
    canvas.drawPath(
      Path()..addPolygon(<Offset>[
        for (int day = 0; day < band.length; day += step)
          Offset(geometry.x(day.toDouble()), geometry.y(band[day].high)),
        Offset(geometry.x(band.length - 1), geometry.y(band.last.high)),
        Offset(geometry.x(band.length - 1), geometry.y(band.last.low)),
        for (int day = band.length - 1; day >= 0; day -= step)
          Offset(geometry.x(day.toDouble()), geometry.y(band[day].low)),
        Offset(geometry.x(0), geometry.y(band.first.low)),
      ], true),
      Paint()..color = look.colors.band,
    );
  }

  void _paintPlan(Canvas canvas, ChartGeometry geometry) {
    if (look.data.plan.length < 2) {
      return;
    }
    final Path line = Path()
      ..addPolygon(look.data.plan.map(geometry.offset).toList(), false);
    final Paint paint = Paint()
      ..color = look.colors.plan
      ..style = PaintingStyle.stroke
      ..strokeWidth = ChartLayout.planWidth;
    const ({double length, double gap}) dash = ChartLayout.planDash;
    for (final PathMetric metric in line.computeMetrics()) {
      for (double at = 0; at < metric.length; at += dash.length + dash.gap) {
        canvas.drawPath(metric.extractPath(at, at + dash.length), paint);
      }
    }
  }

  @override
  bool shouldRepaint(ChartBackgroundPainter oldDelegate) =>
      oldDelegate.look != look;
}

/// Days between two that are drawn: one per pixel is all that shows.
int _dayStep(ChartGeometry geometry) => max(1, (1 / geometry.dayWidth).ceil());

/// Draws the trend, and its end or the chosen day.
class ChartTrendPainter extends CustomPainter {
  /// Creates the painter; [selectedDay] counts from the first day.
  const ChartTrendPainter(this.look, {this.selectedDay});

  /// What to draw and how.
  final ChartLook look;

  /// The day to mark instead of the last one.
  final int? selectedDay;

  @override
  void paint(Canvas canvas, Size size) {
    final ChartGeometry geometry = look.geometry(size);
    canvas.save();
    clipToDays(canvas, geometry);
    _paintTrend(canvas, geometry);
    canvas.restore();
    // On the edge of the days, so outside the clip.
    if (selectedDay case final int day) {
      final double x = geometry.x(day.toDouble());
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, geometry.size.height - look.padding.bottom),
        Paint()
          ..color = look.colors.selection
          ..strokeWidth = ChartLayout.selectionWidth,
      );
      paintChartEnd(
        canvas,
        look.colors,
        Offset(x, geometry.y(look.data.trend[day])),
      );
    } else {
      paintChartEnd(canvas, look.colors, _end(geometry));
    }
  }

  Offset _end(ChartGeometry geometry) => Offset(
    geometry.x(look.data.length.toDouble()),
    geometry.y(look.data.trend.last),
  );

  void _paintTrend(Canvas canvas, ChartGeometry geometry) {
    final List<double> trend = look.data.trend;
    final List<Offset> points = <Offset>[
      for (int day = 0; day < trend.length - 1; day += _dayStep(geometry))
        Offset(geometry.x(day.toDouble()), geometry.y(trend[day])),
      _end(geometry),
    ];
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
        ..color = look.colors.trend
        ..style = PaintingStyle.stroke
        ..strokeWidth = ChartLayout.trendWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(ChartTrendPainter oldDelegate) =>
      oldDelegate.look != look || oldDelegate.selectedDay != selectedDay;
}

/// Draws the end of a line at [center].
void paintChartEnd(Canvas canvas, TrendChartColors colors, Offset center) {
  const ({double radius, double ring}) end = ChartLayout.trendEnd;
  canvas
    ..drawCircle(
      center,
      end.radius + end.ring / 2,
      Paint()..color = colors.background,
    )
    ..drawCircle(
      center,
      end.radius - end.ring / 2,
      Paint()..color = colors.trend,
    );
}
