import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/backup.dart';
import 'package:trale/core/measurement.dart';

/// What a file to import holds.
@immutable
class ImportFile {
  const ImportFile._({
    required this.measurements,
    required this.unreadLines,
    this.backup,
  });

  /// Reads the [content] of a file by its [extension], null if it holds
  /// neither weights nor settings.
  static ImportFile? read(String content, {required String extension}) {
    final ImportFile? file = switch (extension.toLowerCase()) {
      'json' => _readBackup(content),
      'txt' => _readLines(content, _isTxtEntry, parseMeasurementsTxt),
      'csv' => _readLines(
        content,
        (int index, String line) => index > 0,
        // openScale names its columns, Withings starts with date and weight.
        (List<String?> lines) =>
            parseOpenScaleCSV(lines) ?? parseMeasurementsCSV(lines, 0, 1),
      ),
      _ => null,
    };
    return file == null || file.measurements.isEmpty && !file.hasSettings
        ? null
        : file;
  }

  static ImportFile? _readBackup(String content) {
    try {
      final Backup backup = Backup.parse(content);
      return ImportFile._(
        measurements: backup.measurements,
        unreadLines: 0,
        backup: backup,
      );
    } on FormatException catch (e) {
      QPAppLogger.warning('Invalid backup', tag: 'Import', error: e);
      return null;
    }
  }

  static bool _isTxtEntry(int index, String line) => !line.startsWith('#');

  static ImportFile _readLines(
    String content,
    bool Function(int index, String line) isEntry,
    List<Measurement> Function(List<String?> lines) parse,
  ) {
    final List<String> lines = <String>[
      for (final String line in const LineSplitter().convert(content))
        if (line.trim().isNotEmpty) line,
    ];
    final int entries = lines.indexed
        .where(((int, String) line) => isEntry(line.$1, line.$2))
        .length;
    final List<Measurement> measurements = parse(List<String?>.of(lines));
    return ImportFile._(
      measurements: measurements,
      unreadLines: entries - measurements.length,
    );
  }

  /// The weights in the file.
  final List<Measurement> measurements;

  /// Lines that should be entries but could not be read.
  final int unreadLines;

  /// The backup the file is, null for other formats.
  final Backup? backup;

  /// Whether the file holds settings.
  bool get hasSettings => backup?.hasSettings ?? false;
}

/// Parses measurements from text format lines.
List<Measurement> parseMeasurementsTxt(List<String?> lines) {
  final List<Measurement> newMeasurements = <Measurement>[];
  for (final String? line in lines) {
    // parse comments
    if ((line != null) && !line.startsWith('#')) {
      try {
        newMeasurements.add(Measurement.fromString(line: line));
      } on FormatException catch (e) {
        QPAppLogger.warning(
          'Skipping invalid measurement line',
          tag: 'Parser',
          error: e,
        );
      }
    }
  }
  return newMeasurements;
}

/// parse csv format
List<Measurement> parseMeasurementsCSV(
  List<String?> lines,
  int dateIdx,
  int weightIdx, {
  String separator = ',',
  bool hasHeader = true,
  String dateFormat = 'yyyy-MM-dd HH:mm',
}) {
  final List<Measurement> newMeasurements = <Measurement>[];
  if (hasHeader && lines.isNotEmpty) {
    lines.removeAt(0);
  }
  final DateFormat format = DateFormat(dateFormat);
  for (final String? line in lines) {
    if (line == null) {
      continue;
    }
    final List<String> strings = line.split(separator);
    if (strings.length <= dateIdx || strings.length <= weightIdx) {
      QPAppLogger.warning(
        'Invalid column count in CSV line',
        tag: 'Parser',
        error: line,
      );
      continue;
    }
    // catch date and weight parsing errors, including out-of-bounds access
    try {
      // remove all quotes from date String
      final String dateString = strings[dateIdx].replaceAll('"', '');
      final DateTime date = format.parse(dateString);
      final double weight = double.parse(strings[weightIdx]);
      newMeasurements.add(
        Measurement(weight: weight, date: date, isMeasured: true),
      );
    } catch (e) {
      QPAppLogger.warning(
        'Failed to parse CSV date/weight',
        tag: 'Parser',
        error: line,
      );
      continue;
    }
  }

  return newMeasurements;
}

/// get indices of date and weight column
List<int>? openScaleIndices(List<String?> lines, {String separator = ','}) {
  if (lines.isEmpty || lines[0] == null) {
    return null;
  }
  final List<String> names = lines[0]!.split(separator);
  // return idx of value "weight" in names (case-insensitive, trim whitespace)
  final int weightIdx = names.indexWhere(
    (String name) => name.trim().toLowerCase().contains('weight'),
  );
  final int dateIdx = names.indexWhere(
    (String name) => name.trim().toLowerCase().contains('datetime'),
  );
  if (weightIdx == -1 || dateIdx == -1) {
    return null;
  }
  return <int>[dateIdx, weightIdx];
}

/// Parses an OpenScale CSV export, supporting both formats:
///
/// * **Legacy** – a single combined `dateTime` column
///   (`dateTime,weight,fat,…`)
/// * **New** – separate `DATE` and `TIME` columns
///   (`DATE,TIME,…,WEIGHT,…`)
///
/// Column matching is case-insensitive and whitespace-tolerant.
/// Returns `null` when the header cannot be identified as an OpenScale export,
/// so the caller can fall through to another parser (e.g. Withings).
List<Measurement>? parseOpenScaleCSV(
  List<String?> lines, {
  String separator = ',',
}) {
  if (lines.isEmpty || lines[0] == null) {
    return null;
  }
  final List<String> names = lines[0]!
      .split(separator)
      .map((String n) => n.trim().toLowerCase())
      .toList();

  final int weightIdx = names.indexWhere((String n) => n == 'weight');
  if (weightIdx == -1) {
    return null;
  }

  // New format: separate DATE and TIME columns.
  final int dateColIdx = names.indexWhere((String n) => n == 'date');
  final int timeColIdx = names.indexWhere((String n) => n == 'time');
  if (dateColIdx != -1 && timeColIdx != -1) {
    return _parseOpenScaleSplitDatetime(
      lines,
      dateColIdx: dateColIdx,
      timeColIdx: timeColIdx,
      weightIdx: weightIdx,
      separator: separator,
    );
  }

  // Legacy format: combined dateTime column.
  final int dateTimeIdx = names.indexWhere(
    (String n) => n.contains('datetime'),
  );
  if (dateTimeIdx != -1) {
    // parseMeasurementsCSV mutates the list via removeAt(0) — pass a copy.
    return parseMeasurementsCSV(
      List<String?>.from(lines),
      dateTimeIdx,
      weightIdx,
      separator: separator,
    );
  }

  return null;
}

// Parses the new OpenScale format where date and time are in separate columns.
// DATE: "2026-04-23", TIME: "20:30:13.974"
// Combined into ISO-8601 "2026-04-23T20:30:13.974", parsed by DateTime.parse.
List<Measurement> _parseOpenScaleSplitDatetime(
  List<String?> lines, {
  required int dateColIdx,
  required int timeColIdx,
  required int weightIdx,
  String separator = ',',
}) {
  final List<Measurement> result = <Measurement>[];
  // Row 0 is the header; data starts at row 1.
  for (int i = 1; i < lines.length; i++) {
    final String? line = lines[i];
    if (line == null) {
      continue;
    }
    final List<String> cols = line.split(separator);
    if (cols.length <= dateColIdx ||
        cols.length <= timeColIdx ||
        cols.length <= weightIdx) {
      continue;
    }
    try {
      // Build ISO-8601: "2026-04-23T20:30:13.974"
      final String iso =
          '${cols[dateColIdx].trim()}T${cols[timeColIdx].trim()}';
      final DateTime date = DateTime.parse(iso);
      final double weight = double.parse(cols[weightIdx].trim());
      result.add(Measurement(weight: weight, date: date, isMeasured: true));
    } catch (e) {
      QPAppLogger.warning(
        'Failed to parse OpenScale split-datetime row',
        tag: 'Parser',
        error: line,
      );
    }
  }
  return result;
}
