import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';

/// Draws a ruler hanging from the top edge, its pointer in the middle.
class HorizontalRulerPainter extends CustomPainter {
  /// Creates the painter.
  HorizontalRulerPainter({
    required this.grid,
    required this.position,
    required this.trend,
    required this.trendLabel,
    required this.style,
    super.repaint,
  });

  /// The values of the ticks.
  final RulerGrid grid;

  /// The place of the pointer, in ticks from zero.
  final double Function() position;

  /// Where to mark the trend.
  final double? trend;

  /// Text below the mark of the trend.
  final String trendLabel;

  /// Colours and text styles.
  final RulerStyle style;

  double get _labelTop => RulerLayout.pointerLength + RulerLayout.labelGap;

  double get _trendTop =>
      _labelTop + style.lineHeight(style.label) + RulerLayout.trendGap;

  /// Height of the ruler.
  double get height => trend == null
      ? _labelTop + style.lineHeight(style.label)
      : _trendTop +
            RulerLayout.trendArrow.height +
            style.lineHeight(style.note);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final double center = position();
    double xOf(double index) {
      final double distance = (index - center) * RulerLayout.tickSpacing;
      return size.width / 2 + (style.isRtl ? -distance : distance);
    }

    // One step more on either side, for numbers that are cut by the edge.
    final double reach =
        size.width / 2 / RulerLayout.tickSpacing + grid.ticksPerStep;
    final int first = max(0, (center - reach).ceil());
    for (int index = first; index <= center + reach; index++) {
      _paintTick(canvas, index, xOf(index.toDouble()));
    }
    if (trend case final double value) {
      _paintTrend(canvas, xOf(value * grid.ticksPerStep));
    }
    _paintPointer(canvas, size.width / 2);
  }

  void _paintTick(Canvas canvas, int index, double x) {
    final bool major = grid.isMajor(index);
    final double length = major
        ? RulerLayout.tickLengths.major
        : grid.isMedium(index)
        ? RulerLayout.tickLengths.medium
        : RulerLayout.tickLengths.minor;
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, length),
      major
          ? RulerStyle.tickPaint(
              style.majorTick,
              width: RulerLayout.majorTickWidth,
            )
          : RulerStyle.tickPaint(style.tick),
    );
    if (major) {
      paintCenteredText(
        canvas,
        style,
        '${index ~/ grid.ticksPerStep}',
        style.label,
        x: x,
        top: _labelTop,
      );
    }
  }

  void _paintTrend(Canvas canvas, double x) {
    const Size arrow = RulerLayout.trendArrow;
    canvas.drawPath(
      Path()
        ..moveTo(x, _trendTop)
        ..relativeLineTo(arrow.width / 2, arrow.height)
        ..relativeLineTo(-arrow.width, 0)
        ..close(),
      Paint()..color = style.pointer,
    );
    paintCenteredText(
      canvas,
      style,
      trendLabel,
      style.note,
      x: x,
      top: _trendTop + arrow.height,
    );
  }

  void _paintPointer(Canvas canvas, double x) {
    canvas
      ..drawLine(
        Offset(x, 0),
        Offset(x, RulerLayout.pointerLength),
        style.pointerPaint,
      )
      ..drawCircle(
        Offset(x, RulerLayout.knobInset),
        RulerLayout.knobRadius,
        Paint()..color = style.pointer,
      );
  }

  @override
  bool shouldRepaint(HorizontalRulerPainter oldDelegate) => true;
}
