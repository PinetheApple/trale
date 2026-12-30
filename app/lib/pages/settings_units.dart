import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart'
    show QPDateFormatExtension, QPFirstDayExtension;
import 'package:trale/core/date_words.dart';
import 'package:trale/core/first_day.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/print_format.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/choice_control.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/settings/menu_row.dart';

/// Name of a unit of the height.
String heightUnitName(AppLocalizations l10n, TraleUnitHeight unit) =>
    switch (unit) {
      TraleUnitHeight.metric => unit.label,
      TraleUnitHeight.imperial => l10n.feetAndInches,
    };

/// Settings of the units and the dates.
class UnitsSettingsPage extends StatelessWidget {
  /// Creates the page.
  const UnitsSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return AppPage(
      title: l10n.unitsAndDatesTitle,
      children: <Widget>[
        GroupTitle(l10n.units),
        _choice<TraleUnit>(
          context,
          title: l10n.weight,
          options: const <TraleUnit>[TraleUnit.kg, TraleUnit.lb, TraleUnit.st],
          selected: notifier.unit,
          labelOf: (TraleUnit unit) => unit.name,
          onSelected: (TraleUnit unit) => notifier.unit = unit,
        ),
        _choice<TraleUnitPrecision>(
          context,
          title: l10n.stepSize,
          options: TraleUnitPrecision.values,
          selected: notifier.unitPrecision,
          labelOf: (TraleUnitPrecision precision) =>
              precision.settingsName ?? l10n.defaultFormat,
          onSelected: (TraleUnitPrecision precision) =>
              notifier.unitPrecision = precision,
        ),
        _choice<TraleUnitHeight>(
          context,
          title: l10n.lengthUnit,
          options: TraleUnitHeight.values,
          selected: notifier.heightUnit,
          labelOf: (TraleUnitHeight unit) => heightUnitName(l10n, unit),
          onSelected: (TraleUnitHeight unit) => notifier.heightUnit = unit,
        ),
        _dates(context, notifier),
      ],
    );
  }

  Widget _choice<T>(
    BuildContext context, {
    required String title,
    required List<T> options,
    required T selected,
    required String Function(T option) labelOf,
    required ValueChanged<T> onSelected,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppLayout.spaceLg,
      AppLayout.spaceXs,
      AppLayout.spaceLg,
      AppLayout.spaceMd,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppLayout.spaceXs,
      children: <Widget>[
        Text(
          title,
          style: Theme.of(context).textTheme.bodyMedium!.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        SegmentedControl<T>(
          options: options,
          selected: selected,
          labelOf: labelOf,
          onSelected: onSelected,
        ),
      ],
    ),
  );

  Widget _dates(BuildContext context, TraleNotifier notifier) {
    final AppLocalizations l10n = context.l10n;
    final DateWords words = DateWords.of(context);
    return RowGroup(
      title: l10n.datesTitle,
      children: <Widget>[
        MenuRow<TraleDatePrintFormat>(
          title: l10n.dateFormat,
          options: TraleDatePrintFormat.values,
          selected: notifier.datePrintFormat,
          labelOf: (TraleDatePrintFormat format) => format.pattern == null
              ? l10n.sameAsPhone
              : DateFormat(format.pattern).format(words.today),
          onSelected: (TraleDatePrintFormat format) =>
              notifier.datePrintFormat = format,
        ),
        MenuRow<TraleFirstDay>(
          title: l10n.weekStart,
          options: TraleFirstDay.values,
          selected: notifier.firstDay,
          labelOf: (TraleFirstDay day) => switch (day.asDateTimeWeekday) {
            final int weekday => words.weekdayName(weekday),
            null => l10n.sameAsPhone,
          },
          onSelected: (TraleFirstDay day) => notifier.firstDay = day,
        ),
      ],
    );
  }
}
