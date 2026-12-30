import 'dart:math';
import 'dart:ui' show PathMetric, Tangent;

import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';

/// A tape measure that comes in from the side and turns back.
class TapeDrawing extends StatelessWidget {
  /// Creates the drawing.
  const TapeDrawing({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: BodyLayout.tape.height,
      child: CustomPaint(
        painter: _TapePainter(
          tape: Theme.of(context).colorScheme.primary,
          ticks: Theme.of(context).colorScheme.onPrimary,
          isRtl: Directionality.of(context) == TextDirection.rtl,
        ),
      ),
    ),
  );
}

class _TapePainter extends CustomPainter {
  const _TapePainter({
    required this.tape,
    required this.ticks,
    required this.isRtl,
  });

  final Color tape;
  final Color ticks;
  final bool isRtl;

  /// Middle of the tape where it comes in, and radius of its turn.
  static const ({double top, double radius}) _turn = (top: 40, radius: 34);

  /// Length of the end that comes back.
  static const double _end = 50;

  /// Width and distance of the ticks, their length and how far they are off
  /// the middle of the tape.
  static const ({double width, double gap, double length, double offset})
  _ticks = (width: 2, gap: 10, length: 12, offset: 7);

  @override
  void paint(Canvas canvas, Size size) {
    if (isRtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final double turn =
        BodyLayout.tape.width - _turn.radius - BodyLayout.tapeWidth / 2;
    final Rect circle = Rect.fromCircle(
      center: Offset(turn, _turn.top + _turn.radius),
      radius: _turn.radius,
    );
    final Path path = Path()
      ..moveTo(0, _turn.top)
      ..lineTo(turn, _turn.top)
      ..arcTo(circle, -pi / 2, pi, false)
      ..lineTo(turn - _end, circle.bottom);
    canvas.drawPath(
      path,
      Paint()
        ..color = tape
        ..style = PaintingStyle.stroke
        ..strokeWidth = BodyLayout.tapeWidth,
    );
    _paintTicks(canvas, path);
  }

  void _paintTicks(Canvas canvas, Path path) {
    final Paint paint = Paint()
      ..color = ticks
      ..strokeWidth = _ticks.width;
    final PathMetric metric = path.computeMetrics().single;
    for (double at = _ticks.gap / 2; at < metric.length; at += _ticks.gap) {
      final Tangent tangent = metric.getTangentForOffset(at)!;
      final Offset across = Offset(tangent.vector.dy, -tangent.vector.dx);
      final Offset middle = tangent.position + across * _ticks.offset;
      canvas.drawLine(
        middle - across * (_ticks.length / 2),
        middle + across * (_ticks.length / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_TapePainter oldDelegate) =>
      oldDelegate.tape != tape ||
      oldDelegate.ticks != ticks ||
      oldDelegate.isRtl != isRtl;
}
