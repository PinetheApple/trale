import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/theme/app_layout.dart';

/// The last entries of a measurement as a small line.
class BodySparkline extends StatelessWidget {
  /// Creates the line of [entries], which are newest first.
  const BodySparkline({required this.entries, super.key});

  /// The entries to draw.
  final List<BodyMeasurement> entries;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: BodyLayout.sparkline,
    painter: _LinePainter(
      entries: entries,
      color: Theme.of(context).colorScheme.primary,
      background: Theme.of(context).colorScheme.surface,
      isRtl: Directionality.of(context) == TextDirection.rtl,
    ),
  );
}

class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.entries,
    required this.color,
    required this.background,
    required this.isRtl,
  });

  final List<BodyMeasurement> entries;
  final Color color;
  final Color background;
  final bool isRtl;

  @override
  void paint(Canvas canvas, Size size) {
    final List<Offset> points = _points(
      (Offset.zero & size).deflate(BodyLayout.sparklineEnd),
    );
    canvas
      ..drawPath(
        Path()..addPolygon(points, false),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = BodyLayout.sparklineWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawCircle(
        points.first,
        BodyLayout.sparklineEnd + BodyLayout.sparklineRing,
        Paint()..color = background,
      )
      ..drawCircle(
        points.first,
        BodyLayout.sparklineEnd,
        Paint()..color = color,
      );
  }

  /// The newest entry at the end and the others by their days; in the middle
  /// of the height while all are the same.
  List<Offset> _points(Rect area) {
    final Iterable<double> values = entries.map(
      (BodyMeasurement entry) => entry.value,
    );
    final double highest = values.reduce(max);
    final double span = highest - values.reduce(min);
    final int days = max(1, daysBetween(entries.last.day, entries.first.day));
    return <Offset>[
      for (final BodyMeasurement entry in entries)
        if (daysBetween(entry.day, entries.first.day) / days * area.width
            case final double before)
          Offset(
            isRtl ? area.left + before : area.right - before,
            span == 0
                ? area.center.dy
                : area.top + (highest - entry.value) / span * area.height,
          ),
    ];
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      oldDelegate.entries != entries ||
      oldDelegate.color != color ||
      oldDelegate.background != background ||
      oldDelegate.isRtl != isRtl;
}
