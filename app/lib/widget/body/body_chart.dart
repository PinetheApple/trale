import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/body/body_texts.dart';
import 'package:trale/widget/chart/chart_geometry.dart';
import 'package:trale/widget/chart/chart_layers.dart';
import 'package:trale/widget/chart/trend_chart_painter.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';

/// The entries of one measurement over time.
class BodyChart extends StatelessWidget {
  /// Creates the chart of [entries], newest first and at least one.
  const BodyChart({required this.entries, super.key});

  /// The entries to draw.
  final List<BodyMeasurement> entries;

  /// Days the chart covers at least.
  static const int _minDays = 30;

  /// Days before the first entry, as a share of all, which keep it off the
  /// edge.
  static const double _lead = 0.06;

  @override
  Widget build(BuildContext context) {
    final BodyPart part = entries.first.part;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final TrendChartData data = _data(notifier.bodyUnit(part));
    final RulerStyle style = RulerStyle.of(
      context,
      label: Theme.of(context).textTheme.bodySmall!,
    );
    final ChartLook look = chartLook(
      context,
      data,
      axisWidth: chartAxisWidth(style, data),
    );
    return Semantics(
      label: _summary(context, notifier, part),
      image: true,
      child: SizedBox(
        height: BodyLayout.chartHeight,
        width: double.infinity,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: ChartBackgroundPainter(look),
            foregroundPainter: _EntriesPainter(look),
          ),
        ),
      ),
    );
  }

  TrendChartData _data(BodyUnit unit) {
    final DateTime end = entries.first.day;
    final int days = daysBetween(entries.last.day, end);
    final DateTime start = days < _minDays
        ? dayAfter(end, -_minDays)
        : dayAfter(entries.last.day, -(days * _lead).ceil());
    return TrendChartData.ofReadings(
      <ChartPoint>[
        for (final BodyMeasurement entry in entries.reversed)
          (
            day: daysBetween(start, entry.day).toDouble(),
            weight: entry.value / unit.stored,
          ),
      ],
      start: start,
      end: end,
      minSpan: BodyLayout.chartMinSpan,
    );
  }

  String _summary(BuildContext context, TraleNotifier notifier, BodyPart part) {
    final DateWords words = DateWords.of(context);
    return context.l10n.bodyChart(
      name: part.title(context.l10n),
      from: notifier.bodyValue(part, entries.last.value),
      start: words.day(entries.last.day),
      to: notifier.bodyValue(part, entries.first.value),
      end: words.day(entries.first.day),
    );
  }
}

/// Draws the entries as a line, with a dot at each while there is room.
class _EntriesPainter extends CustomPainter {
  const _EntriesPainter(this.look);

  final ChartLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final ChartGeometry geometry = look.geometry(size);
    final List<Offset> points = look.data.readings
        .map(geometry.offset)
        .toList();
    canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..color = look.colors.trend
        ..style = PaintingStyle.stroke
        ..strokeWidth = BodyLayout.sparklineWidth
        ..strokeJoin = StrokeJoin.round,
    );
    final double width = (points.last.dx - points.first.dx).abs();
    if (width >= (points.length - 1) * BodyLayout.minDotSpacing) {
      points.take(points.length - 1).forEach((Offset at) => _dot(canvas, at));
    }
    paintChartEnd(canvas, look.colors, points.last);
  }

  void _dot(Canvas canvas, Offset center) => canvas
    ..drawCircle(
      center,
      BodyLayout.entryDot.radius,
      Paint()..color = look.colors.background,
    )
    ..drawCircle(
      center,
      BodyLayout.entryDot.radius,
      Paint()
        ..color = look.colors.trend
        ..style = PaintingStyle.stroke
        ..strokeWidth = BodyLayout.entryDot.ring,
    );

  @override
  bool shouldRepaint(_EntriesPainter oldDelegate) => oldDelegate.look != look;
}
