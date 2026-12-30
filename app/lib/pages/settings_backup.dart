import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPCapExtension;
import 'package:trale/core/backup_interval.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/user_data.dart';
import 'package:trale/widget/app_message.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/settings/backup_actions.dart';
import 'package:trale/widget/settings/button_row.dart';
import 'package:trale/widget/settings/delete_everything_sheet.dart';
import 'package:trale/widget/settings/formats_sheet.dart';
import 'package:trale/widget/settings/import_sheet.dart';
import 'package:trale/widget/settings/info_box.dart';

/// Backups, the import of older data, and deleting everything.
class BackupSettingsPage extends StatefulWidget {
  /// Creates the page.
  const BackupSettingsPage({super.key});

  @override
  State<BackupSettingsPage> createState() => _BackupSettingsPageState();
}

class _BackupSettingsPageState extends State<BackupSettingsPage> {
  /// The last file, if there was nothing to import in it.
  PickedImport? _failed;

  /// Whether an import or the deletion runs.
  bool _isBusy = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppPage(
      title: l10n.backupAndImport,
      children: <Widget>[
        ..._backup(context),
        GroupTitle(l10n.importTitle),
        if (_failed case final PickedImport failed)
          ..._error(context, failed)
        else
          _importRows(context),
        GroupNote(l10n.importNeverDeletes),
        RowGroup(
          title: l10n.startOver,
          children: <Widget>[
            AppListRow(
              icon: PhosphorIconsRegular.trash,
              title: l10n.deleteEverything,
              subtitle: l10n.deleteEverythingHint,
              destructive: true,
              enabled: !_isBusy,
              onTap: _deleteEverything,
              showChevron: true,
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _backup(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DateWords words = DateWords.of(context);
    final DateTime? last = notifier.latestBackupDate;
    final DateTime? next = notifier.nextBackupDate;
    return <Widget>[
      RowGroup(
        title: l10n.backupTitle,
        children: <Widget>[
          AppListRow(
            title: l10n.lastBackupRow,
            value: last == null ? l10n.never.inCaps : words.day(last),
          ),
          AppListRow(
            title: l10n.remindMeToBackUp,
            subtitle: next == null
                ? null
                : l10n.nextReminder(day: words.day(next)),
            value: notifier.backupInterval.nameLong(context).inCaps,
            onTap: () => _chooseInterval(notifier),
            showChevron: true,
          ),
        ],
      ),
      ButtonRow(
        children: <Widget>[
          FilledButton.icon(
            onPressed: () => exportBackup(context),
            icon: const Icon(PhosphorIconsBold.downloadSimple),
            label: Text(l10n.saveAFile),
          ),
          ElevatedButton.icon(
            onPressed: () => exportBackup(context, share: true),
            icon: const Icon(PhosphorIconsBold.shareNetwork),
            label: Text(l10n.share),
          ),
        ],
      ),
      GroupNote(l10n.backupNotEncrypted),
    ];
  }

  Future<void> _chooseInterval(TraleNotifier notifier) async {
    final BackupInterval? interval = await showChoiceSheet<BackupInterval>(
      context,
      title: context.l10n.remindMeToBackUp,
      options: BackupInterval.values,
      selected: notifier.backupInterval,
      labelOf: (BackupInterval interval) => interval.nameLong(context).inCaps,
    );
    if (interval != null) {
      notifier.backupInterval = interval;
    }
  }

  Widget _importRows(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return RowGroup(
      children: <Widget>[
        AppListRow(
          icon: PhosphorIconsRegular.fileArrowUp,
          title: l10n.chooseFile,
          subtitle: l10n.chooseFileHint,
          enabled: !_isBusy,
          onTap: _import,
          showChevron: true,
        ),
        AppListRow(
          icon: PhosphorIconsRegular.question,
          title: l10n.whichFormats,
          onTap: () => showFormatsSheet(context),
          showChevron: true,
        ),
      ],
    );
  }

  List<Widget> _error(BuildContext context, PickedImport failed) {
    final AppLocalizations l10n = context.l10n;
    return <Widget>[
      InfoBox(
        title: switch (failed.problem) {
          ImportProblem.empty => l10n.importNoWeights(file: failed.name),
          ImportProblem.closed => l10n.importCannotOpen(file: failed.name),
          ImportProblem.unknown => l10n.importUnknown(file: failed.name),
        },
        text: switch (failed.problem) {
          ImportProblem.empty => l10n.importNoWeightsHint,
          ImportProblem.closed => l10n.nothingChanged,
          ImportProblem.unknown => l10n.importUnknownHint,
        },
        isError: true,
      ),
      ButtonRow(
        children: <Widget>[
          ElevatedButton(
            onPressed: () => showFormatsSheet(context),
            child: Text(l10n.seeFormats),
          ),
          FilledButton(
            onPressed: _isBusy ? null : _import,
            child: Text(l10n.chooseAnother),
          ),
        ],
      ),
    ];
  }

  Future<void> _import() async {
    setState(() => _isBusy = true);
    try {
      final PickedImport? picked = await pickImport();
      if (picked == null || !mounted) {
        return;
      }
      setState(() => _failed = picked.file == null ? picked : null);
      if (picked.file == null) {
        return;
      }
      final FileImport import = FileImport(picked.file!);
      final bool? restoresSettings = await showImportSheet(context, import);
      if (restoresSettings == null || !mounted) {
        return;
      }
      final bool isDone = await applyImport(
        context,
        import,
        restoresSettings: restoresSettings,
      );
      if (mounted) {
        showAppMessage(
          context,
          text: isDone
              ? context.l10n.importDone(count: import.added)
              : context.l10n.actionFailed,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _deleteEverything() async {
    if (!await confirmDeleteEverything(context) || !mounted) {
      return;
    }
    setState(() => _isBusy = true);
    // Not that of a settings pane, which closes with the settings.
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    final bool isDone = await Provider.of<TraleNotifier>(
      context,
      listen: false,
    ).deleteEverything();
    if (isDone) {
      navigator.popUntil((Route<dynamic> route) => route.isFirst);
    } else if (mounted) {
      setState(() => _isBusy = false);
    }
    if (navigator.mounted) {
      final AppLocalizations l10n = navigator.context.l10n;
      showAppMessage(
        navigator.context,
        text: isDone ? l10n.everythingDeleted : l10n.actionFailed,
      );
    }
  }
}
