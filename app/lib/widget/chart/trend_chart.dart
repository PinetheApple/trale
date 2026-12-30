import 'package:material_ui/material_ui.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/chart/chart_layers.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';
import 'package:trale/widget/ruler/vertical_ruler.dart';

/// The trend with its readings and its plan, ending at a ruler.
class TrendChart extends StatelessWidget {
  /// Creates the chart of [data].
  const TrendChart({
    required this.data,
    required this.grid,
    required this.summary,
    this.reading,
    this.height = ChartLayout.height,
    super.key,
  });

  /// What the chart draws.
  final TrendChartData data;

  /// The values of the ruler.
  final RulerGrid grid;

  /// The chart in words, for screen readers.
  final String summary;

  /// The latest reading, if the ruler marks it.
  final double? reading;

  /// Height of the chart.
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    label: summary,
    image: true,
    excludeSemantics: true,
    child: SizedBox(
      height: height,
      child: Row(
        // The chart comes last to draw its end on top of the ruler.
        textDirection: Directionality.of(context) == TextDirection.ltr
            ? TextDirection.rtl
            : TextDirection.ltr,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          VerticalRuler(
            min: data.min,
            max: data.max,
            trend: data.trend.last,
            scale: reading,
            plan: data.plan.lastOrNull?.weight,
            grid: grid,
            semanticLabel: summary,
            plotPadding: chartPadding(
              RulerStyle.of(
                context,
                label: Theme.of(context).textTheme.bodySmall!,
              ),
            ),
          ),
          Expanded(child: ChartLayers(data: data)),
        ],
      ),
    ),
  );
}
