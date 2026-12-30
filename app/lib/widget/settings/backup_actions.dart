import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPAppLogger;
import 'package:share_plus/share_plus.dart';
import 'package:trale/core/backup.dart';
import 'package:trale/core/import_file.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/user_data.dart';
import 'package:trale/pages/settings_reminder.dart';
import 'package:trale/widget/app_message.dart';

const String _fileExtension = 'json';

/// Saves or shares a backup and says how it went; false without one, as when
/// the user changes their mind.
Future<bool> exportBackup(BuildContext context, {bool share = false}) async {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final String name =
      'pine-trale_${DateFormat('yyyy-MM-dd').format(DateTime.now())}';
  final bool isDone;
  try {
    final Directory directory = await getTemporaryDirectory();
    final File file = File('${directory.path}/$name.$_fileExtension');
    await file.writeAsString(Backup.current().toJsonString());
    isDone = share ? await _share(file) : await _save(file, name);
    await file.delete();
  } on Exception catch (e) {
    QPAppLogger.error('Failed to back up', tag: 'Backup', error: e);
    if (context.mounted) {
      showAppMessage(context, text: context.l10n.actionFailed);
    }
    return false;
  }
  if (!isDone) {
    return false;
  }
  notifier.latestBackupDate = DateTime.now();
  if (context.mounted) {
    showAppMessage(context, text: context.l10n.backupSaved);
  }
  return true;
}

Future<bool> _save(File file, String name) async =>
    await FileSaver.instance.saveAs(
      name: name,
      file: file,
      fileExtension: _fileExtension,
      mimeType: MimeType.json,
    ) !=
    null;

Future<bool> _share(File file) async {
  final ShareResult result = await SharePlus.instance.share(
    ShareParams(
      files: <XFile>[XFile(file.path)],
      text: 'pine-trale backup',
      title: 'pine-trale backup',
    ),
  );
  return result.status == ShareResultStatus.success;
}

/// Why there is nothing to import in a file.
enum ImportProblem {
  /// It holds neither entries nor settings.
  empty,

  /// It cannot be opened.
  closed,

  /// It is a backup of a version this one does not know.
  unknown,
}

/// A file the user picked.
@immutable
class PickedImport {
  /// Creates the result for the file called [name].
  const PickedImport(
    this.name,
    this.file, {
    this.problem = ImportProblem.empty,
  });

  /// Name of the file.
  final String name;

  /// What it holds, null if that is nothing to import.
  final ImportFile? file;

  /// What is wrong without a [file].
  final ImportProblem problem;
}

/// Lets the user pick a file and reads it, null if they pick none.
Future<PickedImport?> pickImport() async {
  final PlatformFile? picked = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const <String>['json', 'txt', 'csv'],
  );
  if (picked == null) {
    return null;
  }
  try {
    return PickedImport(
      picked.name,
      ImportFile.read(
        await File(picked.path!).readAsString(),
        extension: picked.extension ?? '',
      ),
    );
  } on UnknownBackupFormat {
    return PickedImport(picked.name, null, problem: ImportProblem.unknown);
  } on Exception catch (e) {
    QPAppLogger.warning('Failed to read the file', tag: 'Import', error: e);
    return PickedImport(picked.name, null, problem: ImportProblem.closed);
  }
}

/// Does [import], with the settings of its file if asked to; false with nothing
/// changed if the storage reports an error.
Future<bool> applyImport(
  BuildContext context,
  FileImport import, {
  required bool restoresSettings,
}) async {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final AppLocalizations l10n = context.l10n;
  final bool isDone = await import.apply(restoresSettings: restoresSettings);
  notifier.notify;
  if (isDone && restoresSettings) {
    await applyReminders(l10n);
  }
  return isDone;
}

/// How many entries of each kind, such as '168 weigh-ins, 45 measurements';
/// empty without any.
String entryCounts(
  AppLocalizations l10n, {
  required int weights,
  required int body,
  required int milestones,
}) => <String>[
  if (weights > 0) l10n.weighInCount(count: weights),
  if (body > 0) l10n.measurementCount(count: body),
  if (milestones > 0) l10n.milestoneCount(count: milestones),
].join(', ');
