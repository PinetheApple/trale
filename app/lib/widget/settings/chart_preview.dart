import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/interpolation_preview.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/core/units.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/chart/chart_summary.dart';
import 'package:trale/widget/chart/trend_chart.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/weight_texts.dart';

/// Whether the window is tall enough to keep the preview in view.
bool pinsPreview(BuildContext context) =>
    MediaQuery.sizeOf(context).height >=
    ChartLayout.previewHeight * ChartLayout.pinnedPreviewRatio;

/// The last two months drawn with the settings in use, or an example while
/// there is no trend yet.
class ChartPreview extends StatelessWidget {
  /// Creates the preview.
  const ChartPreview({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Measurement>>(
    // Fires once a new curve is computed.
    stream: MeasurementDatabase().streamController.stream,
    builder: (BuildContext context, _) {
      final TodaySummary summary = TodaySummary.of(
        Provider.of<TraleNotifier>(context),
        today: DateTime.now(),
      );
      final bool isOwn =
          summary.state == TodayState.current ||
          summary.state == TodayState.gap;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _chart(
            context,
            curve: isOwn ? MeasurementInterpolation() : PreviewInterpolation(),
            end: isOwn ? summary.trendDay! : summary.today,
            isOwn: isOwn,
          ),
          const Divider(),
          if (!isOwn) GroupNote(context.l10n.exampleChart),
        ],
      );
    },
  );

  Widget _chart(
    BuildContext context, {
    required MeasurementInterpolationBaseclass curve,
    required DateTime end,
    required bool isOwn,
  }) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final double scaling = notifier.unit.scaling;
    final TrendChartData data = TrendChartData.of(
      curve,
      from: dayAfter(end, -StatsRange.lastTwoMonths.days!),
      end: end,
      unitInKg: scaling,
      minSpan: ChartLayout.minSpanKg / scaling,
      showReadings: !notifier.trendOnly,
      showBand: notifier.showsBand,
      showPlan: isOwn,
    );
    return TrendChart(
      data: data,
      grid: notifier.rulerGrid,
      reading: notifier.trendOnly
          ? null
          : curve.db.measurements.first.weight / scaling,
      summary: chartSummary(context, data),
      height: ChartLayout.previewHeight,
    );
  }
}
