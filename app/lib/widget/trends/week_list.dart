import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPCapExtension;
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/week_rows.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/weight_texts.dart';

/// Shares of the width that the columns get.
const ({int week, int number}) _columns = (week: 4, number: 3);

/// The numbers of the chart week by week, the newest first.
class WeekList extends StatelessWidget {
  /// Creates the list of [weeks] as a sliver.
  const WeekList({required this.weeks, super.key});

  /// The weeks, newest first.
  final List<WeekRow> weeks;

  bool _isStacked(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) >= AppLayout.stackedTextScale;

  @override
  Widget build(BuildContext context) {
    final bool isStacked = _isStacked(context);
    return SliverList.separated(
      itemCount: weeks.length + 1,
      separatorBuilder: (_, _) => const Divider(
        indent: AppLayout.spaceLg,
        endIndent: AppLayout.spaceLg,
      ),
      itemBuilder: (BuildContext context, int index) => index == 0
          ? isStacked
                ? const SizedBox.shrink()
                : _heads(context)
          : isStacked
          ? _stacked(context, weeks[index - 1])
          : _row(context, weeks[index - 1]),
    );
  }

  Widget _heads(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TextStyle style = Theme.of(context).textTheme.bodyMedium!.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    // Every row says what its numbers are.
    return ExcludeSemantics(
      child: _cells(<Widget>[
        Text(l10n.weekOf, style: style),
        Text(l10n.rulerTrend, style: style, textAlign: TextAlign.end),
        Text(l10n.change.inCaps, style: style, textAlign: TextAlign.end),
        Text(l10n.weighIns, style: style, textAlign: TextAlign.end),
      ]),
    );
  }

  Widget _row(BuildContext context, WeekRow week) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final TextTheme text = Theme.of(context).textTheme;
    final ({String title, String summary, String trend}) texts = _texts(
      context,
      week,
    );
    return Semantics(
      label: '${texts.title}, ${texts.trend}, ${texts.summary}',
      excludeSemantics: true,
      child: _cells(<Widget>[
        Text(DateWords.of(context).shortDay(week.start), style: text.rowTitle),
        Text(
          notifier.weightText(week.trend, showUnit: false),
          style: text.titleMedium,
          textAlign: TextAlign.end,
        ),
        Text(
          notifier.changeText(week.change, showUnit: false),
          style: text.bodyLarge,
          textAlign: TextAlign.end,
        ),
        Text(
          '${week.entries}',
          style: text.bodyLarge,
          textAlign: TextAlign.end,
        ),
      ]),
    );
  }

  Widget _stacked(BuildContext context, WeekRow week) {
    final ({String title, String summary, String trend}) texts = _texts(
      context,
      week,
    );
    return AppListRow(
      title: texts.title,
      subtitle: texts.summary,
      value: texts.trend,
    );
  }

  ({String title, String summary, String trend}) _texts(
    BuildContext context,
    WeekRow week,
  ) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return (
      title: l10n.weekOfDay(day: DateWords.of(context).day(week.start)),
      summary: l10n.weekSummary(
        change: notifier.changeText(week.change),
        count: week.entries,
      ),
      trend: notifier.weightText(week.trend),
    );
  }

  Widget _cells(List<Widget> cells) => Container(
    constraints: const BoxConstraints(minHeight: AppLayout.touchTarget),
    padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
    child: Row(
      spacing: AppLayout.spaceXs,
      children: <Widget>[
        for (final (int index, Widget cell) in cells.indexed)
          Expanded(
            flex: index == 0 ? _columns.week : _columns.number,
            child: cell,
          ),
      ],
    ),
  );
}
