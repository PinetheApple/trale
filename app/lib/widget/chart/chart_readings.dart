import 'dart:math';
import 'dart:ui' show PointMode;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/chart/chart_geometry.dart';
import 'package:trale/widget/chart/reading_shapes.dart';
import 'package:trale/widget/chart/trend_chart_painter.dart';

/// Longest chart in days whose readings are large enough to show a shape.
const int _maxDaysWithShapes = 90;

/// The readings of a chart: still dots, or dots a wave runs through now and
/// then.
class ChartReadings extends StatelessWidget {
  /// Creates the readings of [look].
  const ChartReadings({
    required this.look,
    required this.isAnimated,
    required this.hasShapes,
    super.key,
  });

  /// What to draw and how.
  final ChartLook look;

  /// Whether a wave runs through the readings.
  final bool isAnimated;

  /// Whether animated readings are spinning shapes in a short chart.
  final bool hasShapes;

  @override
  Widget build(BuildContext context) {
    if (look.data.readings.isEmpty) {
      return const SizedBox.expand();
    }
    if (isAnimated && !MediaQuery.disableAnimationsOf(context)) {
      return _MovingReadings(
        look: look,
        hasShapes: hasShapes && look.data.length <= _maxDaysWithShapes,
      );
    }
    return CustomPaint(size: Size.infinite, painter: _StillPainter(look));
  }
}

double _radius(ChartGeometry geometry) =>
    geometry.dayWidth < ChartLayout.denseDayWidth
    ? ChartLayout.denseReadingRadius
    : ChartLayout.readingRadius;

Paint _paintOf(ChartLook look) => Paint()
  ..color = look.colors.reading.withValues(alpha: ChartLayout.readingOpacity);

class _StillPainter extends CustomPainter {
  const _StillPainter(this.look);

  final ChartLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final ChartGeometry geometry = look.geometry(size);
    clipToDays(canvas, geometry);
    canvas.drawPoints(
      PointMode.points,
      look.data.readings.map(geometry.offset).toList(),
      _paintOf(look)
        ..strokeWidth = 2 * _radius(geometry)
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_StillPainter oldDelegate) => oldDelegate.look != look;
}

class _MovingReadings extends StatefulWidget {
  const _MovingReadings({required this.look, required this.hasShapes});

  final ChartLook look;
  final bool hasShapes;

  @override
  State<_MovingReadings> createState() => _MovingReadingsState();
}

class _MovingReadingsState extends State<_MovingReadings>
    with SingleTickerProviderStateMixin {
  final Random _random = Random();
  final ValueNotifier<double> _seconds = ValueNotifier<double>(0);
  final Map<DateTime, ReadingMotion> _motions = <DateTime, ReadingMotion>{};
  late final ReadingWave _wave = ReadingWave(_random);
  late final Ticker _ticker = createTicker(_onTick);

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final double seconds =
        elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    final bool wasPassing = _wave.isPassing(_seconds.value);
    _wave.advance(seconds);
    // Plain dots only change while the wave passes.
    if (widget.hasShapes || wasPassing || _wave.isPassing(seconds)) {
      _seconds.value = seconds;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  /// The motion of a reading, kept while the period changes.
  ReadingMotion _motionOf(int day) => _motions.putIfAbsent(
    DateTime(
      widget.look.data.start.year,
      widget.look.data.start.month,
      widget.look.data.start.day + day,
    ),
    () => ReadingMotion(_random),
  );

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _MovingPainter(
      look: widget.look,
      seconds: _seconds,
      wave: _wave,
      motionOf: _motionOf,
      hasShapes: widget.hasShapes,
    ),
  );
}

class _MovingPainter extends CustomPainter {
  const _MovingPainter({
    required this.look,
    required this.seconds,
    required this.wave,
    required this.motionOf,
    required this.hasShapes,
  }) : super(repaint: seconds);

  final ChartLook look;
  final ValueNotifier<double> seconds;
  final ReadingWave wave;
  final ReadingMotion Function(int day) motionOf;
  final bool hasShapes;

  @override
  void paint(Canvas canvas, Size size) {
    final ChartGeometry geometry = look.geometry(size);
    clipToDays(canvas, geometry);
    final Paint paint = _paintOf(look);
    final double radius = _radius(geometry);
    for (final ChartPoint point in look.data.readings) {
      final ReadingMotion motion = motionOf(point.day.round());
      // The wave runs from the last day to the first.
      final double progress = motion.progressAt(
        seconds.value,
        wave,
        1 - point.day / look.data.length,
      );
      final Offset center = geometry.offset(point);
      final double scaled = radius * waveScale(progress);
      if (hasShapes) {
        _paintShape(canvas, center, scaled, motion, progress, paint);
      } else {
        canvas.drawCircle(center, scaled, paint);
      }
    }
  }

  void _paintShape(
    Canvas canvas,
    Offset center,
    double radius,
    ReadingMotion motion,
    double progress,
    Paint paint,
  ) {
    final ReadingOutline outline = wave.outlineAt(
      ReadingMotion.easedMorph(progress),
    );
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(motion.angleAt(seconds.value, progress))
      ..scale(2 * radius * outline.scale)
      ..translate(-outline.centroid.dx, -outline.centroid.dy)
      ..drawPath(outline.path, paint)
      ..restore();
  }

  @override
  bool shouldRepaint(_MovingPainter oldDelegate) =>
      oldDelegate.look != look || oldDelegate.hasShapes != hasShapes;
}
