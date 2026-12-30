import 'package:material_ui/material_ui.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/import_file.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/settings/button_row.dart';

/// Shows what an import of [file] would change and asks whether to go on.
///
/// Returns whether to restore the settings too, or null for no import.
Future<bool?> showImportSheet(BuildContext context, ImportFile file) =>
    showAppSheet<bool>(
      context: context,
      builder: (_) => _ImportSheet(file: file),
    );

class _ImportSheet extends StatefulWidget {
  const _ImportSheet({required this.file});

  final ImportFile file;

  @override
  State<_ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<_ImportSheet> {
  late final ImportPlan _plan = MeasurementDatabase().planImport(
    widget.file.measurements,
  );
  late bool _restoresSettings = widget.file.hasSettings;

  int get _count => widget.file.measurements.length;

  bool get _changesSomething =>
      _plan.added.isNotEmpty || _plan.notes.isNotEmpty || _restoresSettings;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppSheet(
      title: _count == 0
          ? l10n.importSettingsTitle
          : l10n.importEntriesTitle(count: _count),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RowGroup(
            children: <Widget>[
              if (_count > 0) ..._numbers(context),
              if (widget.file.hasSettings)
                SwitchRow(
                  title: l10n.importSettings,
                  subtitle: l10n.importSettingsHint,
                  value: _restoresSettings,
                  onChanged: (bool value) =>
                      setState(() => _restoresSettings = value),
                ),
            ],
          ),
          if (_plan.added.isEmpty && _plan.notes.isEmpty && _count > 0)
            GroupNote(l10n.importNothingNew),
          ButtonRow(
            children: <Widget>[
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.abort),
              ),
              FilledButton(
                onPressed: _changesSomething
                    ? () => Navigator.of(context).pop(_restoresSettings)
                    : null,
                child: Text(
                  _plan.added.isEmpty
                      ? l10n.importApply
                      : l10n.importAdd(count: _plan.added.length),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _numbers(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final int unread = widget.file.unreadLines;
    return <Widget>[
      AppListRow(title: l10n.importNew, value: '${_plan.added.length}'),
      AppListRow(
        title: l10n.importSkipped,
        value: '${_count - _plan.added.length - _plan.notes.length}',
      ),
      if (_plan.notes.isNotEmpty)
        AppListRow(title: l10n.importNotes, value: '${_plan.notes.length}'),
      if (unread > 0) AppListRow(title: l10n.importUnread, value: '$unread'),
      AppListRow(title: l10n.importDates, value: _dates(context)),
    ];
  }

  String _dates(BuildContext context) {
    final DateWords words = DateWords.of(context);
    final List<DateTime> days = <DateTime>[
      for (final Measurement m in widget.file.measurements) m.date,
    ]..sort();
    return context.l10n.dayRange(
      from: words.shortDay(days.first),
      to: words.shortDay(days.last),
    );
  }
}
