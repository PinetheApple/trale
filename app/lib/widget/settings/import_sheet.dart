import 'package:material_ui/material_ui.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/import_file.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/user_data.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/settings/backup_actions.dart';
import 'package:trale/widget/settings/button_row.dart';

/// Shows what [import] would change and asks whether to go on.
///
/// Returns whether to restore the settings too, or null for no import.
Future<bool?> showImportSheet(BuildContext context, FileImport import) =>
    showAppSheet<bool>(
      context: context,
      builder: (_) => _ImportSheet(import: import),
    );

class _ImportSheet extends StatefulWidget {
  const _ImportSheet({required this.import});

  final FileImport import;

  @override
  State<_ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<_ImportSheet> {
  late bool _restoresSettings = _file.hasSettings;

  FileImport get _import => widget.import;

  ImportFile get _file => _import.file;

  int get _count => _file.count;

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
              if (_file.hasSettings)
                SwitchRow(
                  title: l10n.importSettings,
                  subtitle: l10n.importSettingsHint,
                  value: _restoresSettings,
                  onChanged: (bool value) =>
                      setState(() => _restoresSettings = value),
                ),
            ],
          ),
          if (_import.isEmpty && _count > 0) GroupNote(l10n.importNothingNew),
          ButtonRow(
            children: <Widget>[
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.abort),
              ),
              FilledButton(
                onPressed: !_import.isEmpty || _restoresSettings
                    ? () => Navigator.of(context).pop(_restoresSettings)
                    : null,
                child: Text(
                  _import.added == 0
                      ? l10n.importApply
                      : l10n.importAdd(count: _import.added),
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
    final int unread = _file.unreadLines;
    return <Widget>[
      AppListRow(
        title: l10n.importNew,
        subtitle: _file.body.isEmpty && _file.milestones.isEmpty
            ? null
            : entryCounts(
                l10n,
                weights: _import.weights.added.length,
                body: _import.body.length,
                milestones: _import.milestones.length,
              ),
        value: '${_import.added}',
      ),
      AppListRow(title: l10n.importSkipped, value: '${_import.skipped}'),
      if (_import.weights.notes.isNotEmpty)
        AppListRow(
          title: l10n.importNotes,
          value: '${_import.weights.notes.length}',
        ),
      if (unread > 0) AppListRow(title: l10n.importUnread, value: '$unread'),
      AppListRow(title: l10n.importDates, value: _dates(context)),
    ];
  }

  String _dates(BuildContext context) {
    final DateWords words = DateWords.of(context);
    final List<DateTime> days = <DateTime>[
      for (final Measurement m in _file.measurements) m.date,
      for (final BodyMeasurement record in _file.body) record.day,
      for (final Milestone milestone in _file.milestones) milestone.day,
    ]..sort();
    return context.l10n.dayRange(
      from: words.shortDay(days.first),
      to: words.shortDay(days.last),
    );
  }
}
