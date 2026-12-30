import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPCapExtension;
import 'package:trale/core/constants.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/week_rows.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_header.dart';
import 'package:trale/widget/big_number.dart';
import 'package:trale/widget/chart/chart_summary.dart';
import 'package:trale/widget/chart/history_chart.dart';
import 'package:trale/widget/empty_state.dart';
import 'package:trale/widget/log/log_sheet.dart';
import 'package:trale/widget/trends/chart_legend.dart';
import 'package:trale/widget/trends/day_reader.dart';
import 'package:trale/widget/trends/period_bar.dart';
import 'package:trale/widget/trends/stat_groups.dart';
import 'package:trale/widget/trends/week_list.dart';
import 'package:trale/widget/weight_texts.dart';

/// All statistics of a period: its chart or its weeks, and every number.
class TrendsScreen extends StatefulWidget {
  /// Creates the screen for [today].
  const TrendsScreen({
    required this.today,
    required this.onOpenDay,
    required this.hasPane,
    required this.profileButton,
    super.key,
  });

  /// The day the screen is of.
  final DateTime today;

  /// Opens the diary at a day.
  final ValueChanged<DateTime> onOpenDay;

  /// Whether the numbers are beside the chart instead of below it.
  final bool hasPane;

  /// Opens the settings.
  final Widget profileButton;

  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends State<TrendsScreen> {
  bool _isList = false;

  /// The day read in the chart, null for all numbers.
  DateTime? _day;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Measurement>>(
    stream: MeasurementDatabase().streamController.stream,
    builder: (BuildContext context, _) {
      final TodaySummary summary = TodaySummary.of(
        Provider.of<TraleNotifier>(context),
        today: widget.today,
      );
      final bool hasTrend =
          summary.state == TodayState.gap ||
          summary.state == TodayState.current;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppHeader(
            title: context.l10n.navTrends,
            actions: <Widget>[
              if (hasTrend) _toggle(context),
              widget.profileButton,
            ],
          ),
          Expanded(
            child: hasTrend ? _trends(context, summary) : _start(summary),
          ),
        ],
      );
    },
  );

  Widget _toggle(BuildContext context) => IconButton(
    onPressed: () => setState(() => _isList = !_isList),
    tooltip: _isList ? context.l10n.showAsChart : context.l10n.showAsList,
    color: Theme.of(context).colorScheme.onSurface,
    icon: Icon(
      _isList
          ? PhosphorIconsRegular.chartLine
          : PhosphorIconsRegular.listDashes,
    ),
  );

  /// Too few days for a trend.
  Widget _start(TodaySummary summary) {
    final AppLocalizations l10n = context.l10n;
    if (summary.state == TodayState.empty) {
      return SingleChildScrollView(
        child: EmptyState(
          title: l10n.emptyTrendsTitle,
          text: l10n.emptyTrendsText,
          buttonLabel: l10n.logFirstWeight,
          onPressed: () => showLogSheet(context),
        ),
      );
    }
    final int days = daysWithEntries(MeasurementDatabase().sortedMeasurements);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppLayout.spaceLg),
      children: <Widget>[
        _Message(l10n.trendSoon(count: trendFirstDays - days)),
        const EntriesGroup(),
      ],
    );
  }

  Widget _trends(BuildContext context, TodaySummary summary) {
    final MeasurementStats stats = MeasurementStats();
    final DateTime last = stats.toDate.isAfter(summary.trendDay!)
        ? summary.trendDay!
        : stats.toDate;
    final DateTime from = DateUtils.dateOnly(stats.fromDate);
    // After a long break, a short period can start after the last entry.
    final bool hasChart = daysBetween(from, last) >= 0;
    final Widget numbers = StatGroups(
      isCurrent: summary.state == TodayState.current,
    );
    final List<Widget> head = <Widget>[
      PeriodBar(from: from, to: stats.toDate),
      if (summary.state == TodayState.gap) _Message(context.l10n.welcomeBack),
    ];
    final Widget? weeks = _isList && hasChart ? _weeks(from, last) : null;
    if (widget.hasPane) {
      return _panes(
        chart: <Widget>[
          ...head,
          if (hasChart) ..._chart(context, from, last, null),
        ],
        side: weeks ?? SliverToBoxAdapter(child: numbers),
      );
    }
    return _scroll(<Widget>[
      SliverList.list(
        children: <Widget>[
          ...head,
          if (weeks == null && hasChart)
            ..._chart(context, from, last, numbers)
          else if (weeks == null)
            numbers,
        ],
      ),
      ?weeks,
    ]);
  }

  Widget _scroll(List<Widget> slivers) => CustomScrollView(
    slivers: <Widget>[
      ...slivers,
      const SliverPadding(padding: EdgeInsets.only(bottom: AppLayout.spaceLg)),
    ],
  );

  Widget _panes({required List<Widget> chart, required Widget side}) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Expanded(
        flex: AppLayout.paneFlex.main,
        child: _scroll(<Widget>[SliverList.list(children: chart)]),
      ),
      const VerticalDivider(),
      Expanded(flex: AppLayout.paneFlex.side, child: _scroll(<Widget>[side])),
    ],
  );

  Widget _weeks(DateTime from, DateTime last) => WeekList(
    weeks: weekRows(
      from: from,
      to: DateUtils.dateOnly(last),
      firstWeekday:
          (MaterialLocalizations.of(context).firstDayOfWeekIndex - 1) %
              DateTime.daysPerWeek +
          DateTime.monday,
    ),
  );

  /// The number, the chart and what is below it: the chosen day, or the
  /// legend and [numbers].
  List<Widget> _chart(
    BuildContext context,
    DateTime from,
    DateTime last,
    Widget? numbers,
  ) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final TrendChartData data = TrendChartData.of(
      MeasurementInterpolation(),
      from: from,
      end: last,
      unitInKg: notifier.unit.scaling,
      minSpan: ChartLayout.minSpanKg / notifier.unit.scaling,
      showReadings: !notifier.trendOnly,
      showBand: notifier.showsBand,
    );
    final DateTime? chosen = _day;
    final DateTime? day =
        chosen == null ||
            chosen.isBefore(data.start) ||
            chosen.isAfter(data.end)
        ? null
        : chosen;
    return <Widget>[
      _Number(day: day ?? data.end, isChosen: day != null),
      HistoryChart(
        data: data,
        summary: chartSummary(context, data),
        selectedDay: day == null ? null : daysBetween(data.start, day),
        onSelected: (int index) => _read(dayAfter(data.start, index)),
      ),
      if (day == null) ...<Widget>[
        ChartLegend(data: data, onReadDay: () => _read(data.end)),
        ?numbers,
      ] else
        DayReader(
          day: day,
          first: data.start,
          last: data.end,
          onChanged: _read,
          onOpenDay: widget.onOpenDay,
        ),
    ];
  }

  void _read(DateTime? day) {
    if (day != _day) {
      setState(() => _day = day);
    }
  }
}

/// The trend on a day.
class _Number extends StatelessWidget {
  const _Number({required this.day, required this.isChosen});

  final DateTime day;

  /// Whether the user chose the day in the chart.
  final bool isChosen;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DateWords words = DateWords.of(context);
    final String label = isChosen
        ? words.weekday(day).inCaps
        : DateUtils.isSameDay(day, words.today)
        ? context.l10n.trendToday
        : context.l10n.trendOnDay(day: words.day(day));
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppLayout.spaceLg,
          AppLayout.spaceSm,
          AppLayout.spaceLg,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            BigNumber(
              value: notifier.weightText(
                MeasurementInterpolation().interpolationForDay(day)!,
                showUnit: false,
              ),
              unit: notifier.unit.name,
              size: BigNumberSize.small,
            ),
          ],
        ),
      ),
    );
  }
}

/// A sentence about what the numbers are missing.
class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppLayout.spaceLg,
      vertical: AppLayout.spaceSm,
    ),
    child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
  );
}
