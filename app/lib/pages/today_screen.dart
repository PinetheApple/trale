import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPCapExtension;
import 'package:trale/core/daily_sentence.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/app_header.dart';
import 'package:trale/widget/big_number.dart';
import 'package:trale/widget/empty_state.dart';
import 'package:trale/widget/log/log_sheet.dart';
import 'package:trale/widget/ruler/horizontal_ruler.dart';
import 'package:trale/widget/ruler/range_ruler.dart';
import 'package:trale/widget/today/first_steps.dart';
import 'package:trale/widget/today/sentence_text.dart';
import 'package:trale/widget/today/today_chart.dart';
import 'package:trale/widget/today/today_rows.dart';
import 'package:trale/widget/today/trend_info_sheet.dart';
import 'package:trale/widget/weight_texts.dart';

/// How the weight is doing: trend, sentence, chart and a few rows.
class TodayScreen extends StatelessWidget {
  /// Creates the screen for [today].
  const TodayScreen({
    required this.today,
    required this.onOpenDay,
    required this.onOpenTrends,
    required this.onOpenBody,
    this.profileButton,
    super.key,
  });

  /// The day the screen is of.
  final DateTime today;

  /// Opens the diary at a day.
  final ValueChanged<DateTime> onOpenDay;

  /// Opens the statistics.
  final VoidCallback onOpenTrends;

  /// Opens the measurements of the body.
  final VoidCallback onOpenBody;

  /// Opens the settings, null where the screen beside has it.
  final Widget? profileButton;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Measurement>>(
    stream: MeasurementDatabase().streamController.stream,
    builder: (BuildContext context, _) {
      final TodaySummary summary = TodaySummary.of(
        Provider.of<TraleNotifier>(context),
        today: today,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppHeader(
            title: DateWords.of(context).weekday(today).inCaps,
            actions: <Widget>[?profileButton],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: AppLayout.spaceLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: summary.state == TodayState.empty
                    ? _empty(context)
                    : <Widget>[
                        _Reading(summary: summary),
                        ..._below(context, summary),
                      ],
              ),
            ),
          ),
        ],
      );
    },
  );

  List<Widget> _empty(BuildContext context) => <Widget>[
    EmptyState(
      title: context.l10n.emptyTodayTitle,
      text: context.l10n.emptyTodayText,
      buttonLabel: context.l10n.logFirstWeight,
      onPressed: () => showLogSheet(context),
    ),
    const FirstSteps(offersGoal: false),
  ];

  List<Widget> _below(BuildContext context, TodaySummary summary) {
    if (summary.state == TodayState.starting) {
      return <Widget>[
        const SizedBox(height: AppLayout.spaceLg),
        if (!Provider.of<TraleNotifier>(context).trendOnly)
          _StartRuler(weight: summary.weight!),
        const SizedBox(height: AppLayout.spaceXl),
        const FirstSteps(offersGoal: true),
      ];
    }
    return <Widget>[
      if (Provider.of<TraleNotifier>(context).effectiveTargetRange
          case final TargetRange range when range.isBounded)
        _HoldingRuler(trend: summary.weight!, range: range),
      const SizedBox(height: AppLayout.spaceSm),
      TodayChart(summary: summary),
      TodayRows(
        summary: summary,
        onOpenDay: onOpenDay,
        onOpenTrends: onOpenTrends,
        onOpenBody: onOpenBody,
      ),
    ];
  }
}

/// The main number with the sentence, the button to log, or both.
class _Reading extends StatelessWidget {
  const _Reading({required this.summary});

  final TodaySummary summary;

  /// Once there is a trend, the button takes the place of the sentence.
  bool get _hasSentence =>
      summary.isLogged || summary.state != TodayState.current;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DailySentence sentence = summary.sentence!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // The first readings are all there is, and Trend only hides them.
        if (summary.state != TodayState.starting || !notifier.trendOnly)
          _number(context, notifier),
        if (_hasSentence)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppLayout.spaceLg,
              AppLayout.spaceSm,
              AppLayout.spaceLg,
              AppLayout.spaceXs,
            ),
            child: Text(
              sentence.text(context.l10n, notifier),
              style: Theme.of(context).textTheme.sentence,
            ),
          ),
        if (!summary.isLogged) _logButton(context),
      ],
    );
  }

  String _label(BuildContext context) => switch (summary.state) {
    TodayState.empty || TodayState.current => context.l10n.trendWeight,
    TodayState.gap => context.l10n.trendWeightOn(
      day: DateWords.of(context).day(summary.trendDay!),
    ),
    TodayState.starting => switch (summary.sentence) {
      StartingSentence(isFirstDay: true) => context.l10n.firstReading,
      _ => context.l10n.lastReading,
    },
  };

  Widget _number(BuildContext context, TraleNotifier notifier) {
    final ThemeData theme = Theme.of(context);
    final Widget content = Padding(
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
            _label(context),
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          BigNumber(
            value: notifier.weightText(summary.weight!, showUnit: false),
            unit: notifier.unit.name,
          ),
        ],
      ),
    );
    if (summary.state == TodayState.starting) {
      return MergeSemantics(child: content);
    }
    return MergeSemantics(
      child: Semantics(
        button: true,
        onTapHint: context.l10n.trendAndScale,
        child: InkWell(
          onTap: () => showTrendInfoSheet(
            context,
            isGaining:
                notifier.effectiveTargetWeight != null &&
                notifier.weightGoal == WeightGoal.gain,
          ),
          child: content,
        ),
      ),
    );
  }

  Widget _logButton(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppLayout.spaceLg,
      vertical: AppLayout.spaceMd,
    ),
    child: FilledButton.icon(
      onPressed: () => showLogSheet(context),
      icon: const Icon(PhosphorIconsBold.plus),
      label: Text(
        summary.state == TodayState.gap
            ? context.l10n.logWeight
            : context.l10n.logTodaysWeight,
      ),
    ),
  );
}

/// The first readings on a ruler, before there is a trend.
class _StartRuler extends StatelessWidget {
  const _StartRuler({required this.weight});

  final double weight;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final double scaling = notifier.unit.scaling;
    return HorizontalRuler(
      value: weight / scaling,
      grid: notifier.rulerGrid,
      semanticLabel: context.l10n.weight,
      formatValue: (double value) => notifier.weightText(value * scaling),
    );
  }
}

/// Where the trend is in the range to hold.
class _HoldingRuler extends StatelessWidget {
  const _HoldingRuler({required this.trend, required this.range});

  final double trend;
  final TargetRange range;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final double scaling = notifier.unit.scaling;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.spaceLg,
        vertical: AppLayout.spaceMd,
      ),
      child: RangeRuler(
        value: trend / scaling,
        lower: range.lower / scaling,
        upper: range.upper / scaling,
        grid: notifier.rulerGrid,
        semanticLabel: notifier.rangeText(context.l10n, range),
      ),
    );
  }
}
