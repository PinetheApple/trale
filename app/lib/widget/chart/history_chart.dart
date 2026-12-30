import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/chart/chart_geometry.dart';
import 'package:trale/widget/chart/chart_layers.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';

/// The trend over a period with numbers beside its grid; a tap or a drag
/// chooses a day.
class HistoryChart extends StatelessWidget {
  /// Creates the chart of [data].
  const HistoryChart({
    required this.data,
    required this.summary,
    required this.selectedDay,
    required this.onSelected,
    super.key,
  });

  /// What the chart draws.
  final TrendChartData data;

  /// The chart in words, for screen readers.
  final String summary;

  /// The chosen day, counted from the first one.
  final int? selectedDay;

  /// Called with the day at the finger.
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final RulerStyle style = RulerStyle.of(
      context,
      label: Theme.of(context).textTheme.bodySmall!,
    );
    final double axisWidth = _axisWidth(style);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final ChartGeometry geometry = ChartGeometry(
          data: data,
          size: Size(constraints.maxWidth, ChartLayout.height),
          padding: chartPadding(style),
          axisWidth: axisWidth,
          isRtl: style.isRtl,
        );
        void select(Offset position) => onSelected(geometry.dayAt(position.dx));
        return Semantics(
          label: summary,
          image: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            // The buttons below do the same for screen readers.
            excludeFromSemantics: true,
            onTapUp: (TapUpDetails details) => select(details.localPosition),
            onHorizontalDragStart: (DragStartDetails details) =>
                select(details.localPosition),
            onHorizontalDragUpdate: (DragUpdateDetails details) =>
                select(details.localPosition),
            child: SizedBox(
              height: ChartLayout.height,
              child: ChartLayers(
                data: data,
                axisWidth: axisWidth,
                selectedDay: selectedDay,
              ),
            ),
          ),
        );
      },
    );
  }

  double _axisWidth(RulerStyle style) {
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
}
