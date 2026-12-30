import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPCapExtension;
import 'package:trale/core/body_database.dart';
import 'package:trale/core/body_history.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_component_themes.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_menu.dart';
import 'package:trale/widget/app_message.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/body/body_chart.dart';
import 'package:trale/widget/body/body_texts.dart';
import 'package:trale/widget/body/log_measurements_button.dart';
import 'package:trale/widget/body/measuring_help.dart';
import 'package:trale/widget/choice_control.dart';
import 'package:trale/widget/goal/labelled_number.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/log/entry_actions.dart';
import 'package:trale/widget/log/log_sheet.dart';

/// How far back the chart of a measurement goes.
enum _Period {
  /// Three months.
  quarter(3),

  /// Six months.
  half(6),

  /// Everything.
  all(null);

  const _Period(this.months);

  final int? months;
}

/// One measurement of the body: its chart, its changes and its entries.
class BodyPartPage extends StatefulWidget {
  /// Creates the page of [part].
  const BodyPartPage({required this.part, super.key});

  /// What was measured.
  final BodyPart part;

  @override
  State<BodyPartPage> createState() => _BodyPartPageState();
}

class _BodyPartPageState extends State<BodyPartPage> {
  _Period _period = _Period.all;
  bool _showsAll = false;

  /// Entries that show at first.
  static const int _firstEntries = 10;

  BodyPart get _part => widget.part;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Measurement>>(
    stream: MeasurementDatabase().streamController.stream,
    builder: (BuildContext context, _) {
      final List<BodyMeasurement> entries = BodyDatabase().of(_part);
      return AppPage(
        title: _part.title(context.l10n),
        actions: <Widget>[_menu(context)],
        slivers: <Widget>[
          if (entries.isNotEmpty) _entries(context, entries),
          SliverToBoxAdapter(child: MeasuringHelp(part: _part)),
        ],
        children: entries.isEmpty
            ? <Widget>[
                GroupNote(context.l10n.notMeasuredYet),
                const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppLayout.spaceLg,
                    vertical: AppLayout.spaceSm,
                  ),
                  child: LogMeasurementsButton(),
                ),
              ]
            : _summary(context, entries),
      );
    },
  );

  Widget _menu(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final bool isTracked = notifier.trackedParts.contains(_part);
    return AppMenu(
      builder: (BuildContext context, MenuController menu) => IconButton(
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
        color: Theme.of(context).colorScheme.onSurface,
        icon: const Icon(PhosphorIconsBold.dotsThreeVertical),
      ),
      children: <Widget>[
        MenuItemButton(
          style: menuItemStyle(context, isSelected: false),
          onPressed: () => showLogSheet(context, side: LogSide.measurements),
          child: Text(l10n.logMeasurements),
        ),
        if (isTracked)
          MenuItemButton(
            style: menuItemStyle(context, isSelected: false),
            onPressed: () => _stopTracking(notifier),
            child: Text(l10n.stopTracking),
          ),
      ],
    );
  }

  void _stopTracking(TraleNotifier notifier) {
    final BuildContext lasting = lastingContext(context);
    final List<BodyPart> before = notifier.trackedParts;
    notifier.trackedParts = <BodyPart>[
      for (final BodyPart part in before)
        if (part != _part) part,
    ];
    Navigator.of(context).pop();
    showAppMessage(
      lasting,
      text: lasting.l10n.trackingStopped(name: _part.title(lasting.l10n)),
      actionLabel: lasting.l10n.undo,
      onAction: () => notifier.trackedParts = before,
    );
  }

  List<Widget> _summary(BuildContext context, List<BodyMeasurement> entries) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final BodyMeasurement last = entries.first;
    final int? months = _period.months;
    final List<BodyMeasurement> shown = months == null
        ? entries
        : entries
              .where(
                (BodyMeasurement entry) => !entry.day.isBefore(
                  DateTime.utc(
                    last.day.year,
                    last.day.month - months,
                    last.day.day,
                  ),
                ),
              )
              .toList();
    return <Widget>[
      LabelledNumber(
        label: DateWords.of(context).weekday(last.day).inCaps,
        value: notifier.bodyNumber(_part, last.value),
        unit: notifier.bodyUnit(_part).symbol,
      ),
      const SizedBox(height: AppLayout.spaceMd),
      BodyChart(entries: shown),
      Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppLayout.spaceSm,
          vertical: AppLayout.spaceXs,
        ),
        child: PeriodTabs<_Period>(
          options: _Period.values,
          selected: _period,
          labelOf: (_Period period) => switch (period.months) {
            final int months => l10n.periodMonths(count: months),
            null => l10n.periodAll,
          },
          semanticsLabelOf: (_Period period) => switch (period.months) {
            final int months => l10n.periodMonthsLong(count: months),
            null => l10n.periodAll,
          },
          onSelected: (_Period period) => setState(() => _period = period),
        ),
      ),
      if (entries.length > 1) _changes(context, entries, shown.last),
    ];
  }

  Widget _changes(
    BuildContext context,
    List<BodyMeasurement> entries,
    BodyMeasurement first,
  ) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DateWords words = DateWords.of(context);
    final BodyChange recent = recentChange(entries)!;
    final DateTime? since = recent.since;
    return RowGroup(
      children: <Widget>[
        AppListRow(
          title: since == null
              ? l10n.pastMonth
              : l10n.sinceDay(day: words.day(since)),
          value: notifier.bodyChange(_part, recent.change),
        ),
        if (first.day != entries.first.day && first.day != since)
          AppListRow(
            title: l10n.sinceDay(day: words.day(first.day)),
            value: notifier.bodyChange(
              _part,
              entries.first.value - first.value,
            ),
          ),
      ],
    );
  }

  Widget _entries(BuildContext context, List<BodyMeasurement> entries) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DateWords words = DateWords.of(context);
    final bool isCut = !_showsAll && entries.length > _firstEntries;
    return SliverMainAxisGroup(
      slivers: <Widget>[
        SliverToBoxAdapter(child: GroupTitle(l10n.entriesTitle)),
        SliverList.separated(
          itemCount: isCut ? _firstEntries : entries.length,
          separatorBuilder: (_, _) => const Divider(
            indent: AppLayout.spaceLg,
            endIndent: AppLayout.spaceLg,
          ),
          itemBuilder: (BuildContext context, int index) => AppListRow(
            title: words.day(entries[index].day),
            value: notifier.bodyValue(_part, entries[index].value),
            onTap: () => showEditMeasurements(context, <BodyMeasurement>[
              entries[index],
            ]),
            showChevron: true,
          ),
        ),
        if (isCut)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppLayout.spaceLg,
                vertical: AppLayout.spaceSm,
              ),
              child: ElevatedButton(
                onPressed: () => setState(() => _showsAll = true),
                child: Text(l10n.showAllEntries(count: entries.length)),
              ),
            ),
          ),
      ],
    );
  }
}
