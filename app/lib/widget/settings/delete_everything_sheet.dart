import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/body_database.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_component_themes.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/settings/backup_actions.dart';

/// Says what deleting everything removes and asks whether to do it.
Future<bool> confirmDeleteEverything(BuildContext context) async =>
    await showAppSheet<bool>(
      context: context,
      builder: (_) => const _DeleteEverythingSheet(),
    ) ??
    false;

class _DeleteEverythingSheet extends StatefulWidget {
  const _DeleteEverythingSheet();

  @override
  State<_DeleteEverythingSheet> createState() => _DeleteEverythingSheetState();
}

class _DeleteEverythingSheetState extends State<_DeleteEverythingSheet> {
  /// Keeps a double tap on the row from reaching the button.
  late final Timer _timer;
  bool _isArmed = false;

  /// Whether a backup was saved here, as the message is behind the sheet.
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      AppMotion.dangerDelay,
      () => setState(() => _isArmed = true),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _saveBackup() async {
    final bool isSaved = await exportBackup(context);
    if (mounted) {
      setState(() => _isSaved = isSaved);
    }
  }

  String _text(AppLocalizations l10n) {
    final String entries = entryCounts(
      l10n,
      weights: MeasurementDatabase().nMeasurements,
      body: BodyDatabase().records.length,
      milestones: MilestoneDatabase().records.length,
    );
    return entries.isEmpty
        ? l10n.deleteSettingsText
        : l10n.deleteEverythingText(entries: entries);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppSheet(
      title: l10n.deleteEverythingTitle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppLayout.spaceSm,
          children: <Widget>[
            Text(
              <String>[
                _text(l10n),
                if (Provider.of<TraleNotifier>(
                  context,
                ).healthConnectExportEnabled)
                  l10n.deleteKeepsHealthConnect,
              ].join(' '),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            ElevatedButton.icon(
              onPressed: _isSaved ? null : _saveBackup,
              icon: Icon(
                _isSaved
                    ? PhosphorIconsBold.check
                    : PhosphorIconsBold.downloadSimple,
              ),
              label: Text(_isSaved ? l10n.backupSaved : l10n.saveBackupFirst),
            ),
            FilledButton(
              onPressed: _isArmed
                  ? () => Navigator.of(context).pop(true)
                  : null,
              style: dangerButtonStyle(context),
              child: Text(l10n.deleteEverything),
            ),
          ],
        ),
      ),
    );
  }
}
