import 'package:material_ui/material_ui.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/user_data.dart';
import 'package:trale/widget/app_message.dart';
import 'package:trale/widget/settings/backup_actions.dart';
import 'package:trale/widget/settings/import_sheet.dart';
import 'package:trale/widget/settings/info_box.dart';

/// Lets the user pick a file, shows what it would add and adds it.
///
/// Calls [onPicked] with every file picked, also one with nothing to import;
/// true once the import is done.
Future<bool> importFromFile(
  BuildContext context, {
  required ValueChanged<PickedImport> onPicked,
}) async {
  final PickedImport? picked = await pickImport();
  if (picked == null || !context.mounted) {
    return false;
  }
  onPicked(picked);
  if (picked.file == null) {
    return false;
  }
  final FileImport import = FileImport(picked.file!);
  final bool? restoresSettings = await showImportSheet(context, import);
  if (restoresSettings == null || !context.mounted) {
    return false;
  }
  final bool isDone = await applyImport(
    context,
    import,
    restoresSettings: restoresSettings,
  );
  if (context.mounted) {
    showAppMessage(
      context,
      text: isDone
          ? context.l10n.importDone(count: import.added)
          : context.l10n.actionFailed,
    );
  }
  return isDone;
}

/// Says why there was nothing to import in a file.
class ImportProblemBox extends StatelessWidget {
  /// Creates the box for the file that was [picked].
  const ImportProblemBox(this.picked, {super.key});

  /// The file.
  final PickedImport picked;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return InfoBox(
      title: switch (picked.problem) {
        ImportProblem.empty => l10n.importNoWeights(file: picked.name),
        ImportProblem.closed => l10n.importCannotOpen(file: picked.name),
        ImportProblem.unknown => l10n.importUnknown(file: picked.name),
      },
      text: switch (picked.problem) {
        ImportProblem.empty => l10n.importNoWeightsHint,
        ImportProblem.closed => l10n.nothingChanged,
        ImportProblem.unknown => l10n.importUnknownHint,
      },
      isError: true,
    );
  }
}
