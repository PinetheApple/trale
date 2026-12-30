import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/core/units.dart';
import 'package:trale/widget/weight_texts.dart';

/// What the chart of [data] shows, in words for screen readers.
String chartSummary(BuildContext context, TrendChartData data) {
  final AppLocalizations l10n = context.l10n;
  final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
  String text(double inUnit) =>
      notifier.weightText(inUnit * notifier.unit.scaling);
  final String from = text(data.trend.first);
  final String to = text(data.trend.last);
  final DateWords words = DateWords.of(context);
  final String day = words.day(data.start);
  return <String>[
    if (from == to)
      l10n.chartHeld(weight: to, day: day)
    else if (data.trend.last < data.trend.first)
      l10n.chartFell(from: from, to: to, day: day)
    else
      l10n.chartRose(from: from, to: to, day: day),
    if (data.plan.lastOrNull case final ChartPoint plan
        when DateUtils.isSameDay(data.end, words.today))
      l10n.chartPlan(weight: text(plan.weight)),
  ].join(' ');
}
