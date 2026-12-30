import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/log/day_sheet.dart';

/// Opens the periods of Trends; a tap on one takes it.
Future<void> showPeriodSheet(BuildContext context) =>
    showAppSheet<void>(context: context, builder: (_) => const _PeriodSheet());

/// Name of a period with a fixed length.
String periodName(AppLocalizations l10n, StatsRange range) => switch (range) {
  StatsRange.lastMonth => l10n.periodLastMonth,
  StatsRange.lastTwoMonths => l10n.periodLastTwoMonths,
  StatsRange.lastHalfYear => l10n.periodLastHalfYear,
  StatsRange.lastYear => l10n.periodLastYear,
  StatsRange.sinceTarget => l10n.periodSinceGoal,
  StatsRange.all => l10n.periodAllEntries,
  StatsRange.custom => l10n.periodCustom,
};

class _PeriodSheet extends StatefulWidget {
  const _PeriodSheet();

  @override
  State<_PeriodSheet> createState() => _PeriodSheetState();
}

class _PeriodSheetState extends State<_PeriodSheet> {
  final DateTime _today = DateTime.now();
  final DateTime _firstEntry = MeasurementDatabase().firstDate;

  TraleNotifier get _notifier =>
      Provider.of<TraleNotifier>(context, listen: false);

  /// Whether the two days of the custom period show.
  late bool _isCustom = _notifier.statsRange == StatsRange.custom;
  late DateTime? _from = _notifier.statsRangeFrom;
  late DateTime? _to = _notifier.statsRangeTo;

  void _choose(StatsRange range) {
    if (range == StatsRange.custom) {
      setState(() => _isCustom = true);
      return;
    }
    _notifier.statsRange = range;
    Navigator.of(context).pop();
  }

  void _takeCustom() {
    _notifier
      ..statsRangeFrom = _from
      ..statsRangeTo = _to
      ..statsRange = StatsRange.custom;
    Navigator.of(context).pop();
  }

  Future<void> _chooseDay({required bool isFrom}) async {
    final AppLocalizations l10n = context.l10n;
    final DateTime? day = await showDaySheet(
      context,
      title: isFrom ? l10n.periodFrom : l10n.periodTo,
      confirmLabel: (String day) => l10n.useDay(day: day),
      selected: (isFrom ? _from : _to) ?? (isFrom ? _firstEntry : _today),
      firstDay: isFrom ? _firstEntry : _from,
      lastDay: isFrom ? _to : _today,
    );
    if (day == null || !mounted) {
      return;
    }
    setState(() {
      if (isFrom) {
        _from = DateUtils.dateOnly(day);
      } else {
        _to = DateUtils.dateOnly(day);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final StatsRange selected = _isCustom
        ? StatsRange.custom
        : _notifier.statsRange;
    return AppSheet(
      title: l10n.period,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RowGroup(
            children: <Widget>[
              for (final StatsRange range in StatsRangeExtension.offered(
                span: daysBetween(_firstEntry, _today),
                hasGoal: _notifier.userTargetWeightSetDate != null,
              ))
                RadioRow(
                  title: periodName(l10n, range),
                  value: _valueOf(range),
                  isSelected: range == selected,
                  onTap: () => _choose(range),
                ),
            ],
          ),
          if (_isCustom) ..._customDays(context),
        ],
      ),
    );
  }

  String? _valueOf(StatsRange range) {
    final DateWords words = DateWords.of(context);
    return switch (range) {
      StatsRange.sinceTarget => words.day(_notifier.userTargetWeightSetDate!),
      StatsRange.all => words.day(_firstEntry),
      StatsRange.custom when !_isCustom => context.l10n.chooseBothDates,
      _ => null,
    };
  }

  List<Widget> _customDays(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final DateWords words = DateWords.of(context);
    Widget row(String title, DateTime? day, {required bool isFrom}) =>
        AppListRow(
          icon: PhosphorIconsRegular.calendarBlank,
          title: title,
          value: day == null ? l10n.chooseDay : words.day(day),
          showChevron: true,
          onTap: () => _chooseDay(isFrom: isFrom),
        );
    return <Widget>[
      const Divider(indent: AppLayout.spaceLg, endIndent: AppLayout.spaceLg),
      RowGroup(
        children: <Widget>[
          row(l10n.periodFrom, _from, isFrom: true),
          row(l10n.periodTo, _to, isFrom: false),
        ],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppLayout.spaceLg,
          AppLayout.spaceMd,
          AppLayout.spaceLg,
          0,
        ),
        child: FilledButton(
          onPressed: _from == null || _to == null ? null : _takeCustom,
          child: Text(l10n.showPeriod),
        ),
      ),
    ];
  }
}
