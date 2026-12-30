import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/zoom_level.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/choice_control.dart';
import 'package:trale/widget/today/trend_chart.dart';
import 'package:trale/widget/weight_texts.dart';

/// The chart of Today with the tabs for its period.
class TodayChart extends StatelessWidget {
  /// Creates the chart for [summary], which has a trend.
  const TodayChart({required this.summary, super.key});

  /// What Today shows.
  final TodaySummary summary;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final AppLocalizations l10n = context.l10n;
    final List<ZoomLevel> periods = ZoomLevelExtension.offered(
      daysBetween(MeasurementDatabase().firstDate, summary.trendDay!),
    );
    // Without the entries that filled it, a long period shows all there are.
    final ZoomLevel period = periods.contains(notifier.zoomLevel)
        ? notifier.zoomLevel
        : ZoomLevel.all;
    final double scaling = notifier.unit.scaling;
    final TrendChartData data = TrendChartData.of(
      end: summary.trendDay!,
      days: period.days,
      unitInKg: scaling,
      minSpan: ChartLayout.minSpanKg / scaling,
    );
    return Column(
      children: <Widget>[
        TrendChart(
          data: data,
          grid: notifier.rulerGrid,
          reading: summary.lastEntry!.measurement.weight / scaling,
          summary: _summary(context, data),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppLayout.spaceSm,
            vertical: AppLayout.spaceXs,
          ),
          child: PeriodTabs<ZoomLevel>(
            options: periods,
            selected: period,
            labelOf: (ZoomLevel level) => _shortName(l10n, level),
            semanticsLabelOf: (ZoomLevel level) => _longName(l10n, level),
            onSelected: (ZoomLevel level) => notifier.zoomLevel = level,
          ),
        ),
      ],
    );
  }

  String _shortName(AppLocalizations l10n, ZoomLevel level) =>
      switch (level.months) {
        null => l10n.periodAll,
        final int months when months < DateTime.monthsPerYear =>
          l10n.periodMonths(count: months),
        final int months => l10n.periodYears(
          count: months ~/ DateTime.monthsPerYear,
        ),
      };

  String _longName(AppLocalizations l10n, ZoomLevel level) =>
      switch (level.months) {
        null => l10n.periodAll,
        final int months when months < DateTime.monthsPerYear =>
          l10n.periodMonthsLong(count: months),
        final int months => l10n.periodYearsLong(
          count: months ~/ DateTime.monthsPerYear,
        ),
      };

  String _summary(BuildContext context, TrendChartData data) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final double scaling = notifier.unit.scaling;
    String text(double inUnit) => notifier.weightText(inUnit * scaling);
    final String from = text(data.trend.first);
    final String to = text(data.trend.last);
    final String day = DateWords.of(context).day(data.start);
    final String trend = from == to
        ? l10n.chartHeld(weight: to, day: day)
        : data.trend.last < data.trend.first
        ? l10n.chartFell(from: from, to: to, day: day)
        : l10n.chartRose(from: from, to: to, day: day);
    return <String>[
      trend,
      if (data.plan.lastOrNull case final ChartPoint plan)
        l10n.chartPlan(weight: text(plan.weight)),
    ].join(' ');
  }
}
