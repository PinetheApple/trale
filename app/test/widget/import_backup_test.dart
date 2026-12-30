import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trale/core/backup.dart';
import 'package:trale/core/import_file.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/widget/settings/backup_actions.dart';

import '../helpers/widget_test_helper.dart';

// Covers which file is handed to the parser and how its extension decides
// between the json, txt and csv branches. The parsers themselves are covered
// by import_parser_test.dart.

/// Stands in for the picked file without going near the platform channel.
///
/// Only [name] and [uri] are real: `path` and `extension` are what
/// pickImport reads, and both are computed by [PlatformFile] itself from
/// those two — so this exercises the same getters the app relies on.
final class _FakePickedFile extends PlatformFile {
  _FakePickedFile({required this.name, required this.uri});

  @override
  final String name;

  @override
  final Uri uri;

  // Forwards the members pickImport never touches (xFile, length,
  // readAsBytes, readAsByteStream) so they need not be implemented.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Returns a canned result and records how it was asked for.
final class _FakePicker extends FilePickerPlatform {
  _FakePicker(this.result);

  final PlatformFile? result;

  int calls = 0;
  FileType? requestedType;
  List<String>? requestedExtensions;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    void Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    calls++;
    requestedType = type;
    requestedExtensions = allowedExtensions;
    return result;
  }
}

void main() {
  late Directory tempDir;

  setUp(() async {
    await setUpWidgetTestDependencies();
    tempDir = Directory.systemTemp.createTempSync('trale_import_test');
  });

  tearDown(() {
    resetWidgetTestDependencies();
    FilePickerPlatform.instance = MethodChannelFilePicker();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  const String traleBackup =
      '# This file was created with trale.\n'
      '#Date weight[kg]\n'
      '2024-03-01T08:00:00.000 75.5000000000\n'
      '2024-03-02T08:00:00.000 76.0000000000\n'
      '2024-03-03T08:00:00.000 74.2000000000';

  const String openScaleCsv =
      'dateTime,weight\n'
      '2024-03-01 08:00,80.1\n'
      '2024-03-02 08:00,80.4';

  /// Writes [content] to [filename] and points a fake picker at it.
  _FakePicker installPicker(String filename, {String? content}) {
    PlatformFile? picked;
    if (content != null) {
      final File file = File('${tempDir.path}/$filename')
        ..writeAsStringSync(content);
      picked = _FakePickedFile(name: filename, uri: Uri.file(file.path));
    }
    final _FakePicker picker = _FakePicker(picked);
    FilePickerPlatform.instance = picker;
    return picker;
  }

  test('a picked legacy .txt backup is routed to the txt parser', () async {
    installPicker('trale_legacy.txt', content: traleBackup);

    expect((await pickImport())!.file!.measurements, hasLength(3));
  });

  test('a picked .csv backup is routed to the csv parser', () async {
    installPicker('openscale.csv', content: openScaleCsv);

    expect((await pickImport())!.file!.measurements, hasLength(2));
  });

  test('a file without an extension is refused, not guessed', () async {
    installPicker('backup', content: traleBackup);

    expect((await pickImport())!.file, isNull);
  });

  // The point of the whole feature: what the app writes out has to come back
  // in unchanged.  Runs the real export string through the real parser.
  test('an exported backup parses back to the same measurements', () async {
    final List<Measurement> original = <Measurement>[
      Measurement(weight: 75.5, date: DateTime(2024, 3, 1, 8)),
      Measurement(weight: 76.0, date: DateTime(2024, 3, 2, 8)),
      Measurement(weight: 74.2, date: DateTime(2024, 3, 3, 8)),
    ];
    MeasurementDatabase.testInstance = MeasurementDatabase.forTestingWithData(
      original,
    );
    installPicker(
      'trale_roundtrip.json',
      content: Backup.current().toJsonString(),
    );

    final ImportFile file = (await pickImport())!.file!;

    expect(
      file.measurements.map((Measurement m) => (m.date, m.weight)),
      unorderedEquals(original.map((Measurement m) => (m.date, m.weight))),
    );
  });
}
