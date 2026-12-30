import 'package:hive_ce/hive.dart';
import 'package:trale/core/constants.dart' as constants;
import 'package:trale/core/iso_day.dart';
import 'package:trale/core/units.dart';

part 'body_measurement.g.dart';

/// What can be measured of a body.
@HiveType(typeId: 2)
enum BodyPart {
  /// Waist, in cm.
  @HiveField(0)
  waist(plausible: (min: 40, max: 250)),

  /// Hips, in cm.
  @HiveField(1)
  hips(plausible: (min: 50, max: 250)),

  /// Chest, in cm.
  @HiveField(2)
  chest(plausible: (min: 50, max: 250)),

  /// Upper arm, in cm.
  @HiveField(3)
  upperArm(plausible: (min: 10, max: 80)),

  /// Thigh, in cm.
  @HiveField(4)
  thigh(plausible: (min: 20, max: 130)),

  /// Body fat, in percent.
  @HiveField(5)
  bodyFat(plausible: (min: 2, max: 70), limit: 100, typoDistance: 0.6);

  const BodyPart({
    required this.plausible,
    this.limit = 1000,
    this.typoDistance = constants.typoDistance,
  });

  /// Values that a first entry is not asked about.
  final ({double min, double max}) plausible;

  /// The value everything possible is below.
  final double limit;

  /// Distance from the entry closest in time, as a fraction, from which a
  /// value is asked about.
  final double typoDistance;

  /// Whether [value] can be right at all.
  bool isPossible(double value) => value > 0 && value < limit;

  /// The unit it is written in where heights are in [heightUnit].
  BodyUnit unit(TraleUnitHeight heightUnit) => this == BodyPart.bodyFat
      ? BodyUnit.percent
      : switch (heightUnit) {
          TraleUnitHeight.metric => BodyUnit.centimetre,
          TraleUnitHeight.imperial => BodyUnit.inch,
        };
}

/// Stored form of [parts]: their names in the order of [BodyPart], separated
/// by commas.
String encodeBodyParts(Iterable<BodyPart> parts) => <String>[
  for (final BodyPart part in BodyPart.values)
    if (parts.contains(part)) part.name,
].join(',');

/// The parts stored as [value] by [encodeBodyParts].
List<BodyPart> decodeBodyParts(String value) => <BodyPart>[
  if (value.isNotEmpty)
    for (final String name in value.split(',')) BodyPart.values.byName(name),
];

/// Whether [value] is a form [encodeBodyParts] writes.
bool isBodyParts(String value) =>
    value.isEmpty ||
    value.split(',').every(BodyPart.values.asNameMap().containsKey) &&
        encodeBodyParts(decodeBodyParts(value)) == value;

/// The units measurements are written in.
enum BodyUnit {
  /// Centimetres, in which lengths are stored.
  centimetre('cm', stored: 1, decimals: (least: 1, most: 1)),

  /// Inches, whose quarters need two decimals.
  inch('in', stored: 2.54, decimals: (least: 1, most: 2)),

  /// Percent.
  percent('%', stored: 1, decimals: (least: 1, most: 1));

  const BodyUnit(this.symbol, {required this.stored, required this.decimals});

  /// What follows a value.
  final String symbol;

  /// One of the unit, as it is stored.
  final double stored;

  /// Fewest and most decimals of a value.
  final ({int least, int most}) decimals;

  /// The number for the [stored] value, without its sign, such as '88.5'.
  String format(double stored) {
    final String text = (stored.abs() / this.stored).toStringAsFixed(
      decimals.most,
    );
    return decimals.most > decimals.least && text.endsWith('0')
        ? text.substring(0, text.length - 1)
        : text;
  }

  /// The value to store for [text], with '.' or ',' before the decimals; null
  /// if it is not a number.
  double? parse(String text) {
    final double? value = double.tryParse(text.trim().replaceAll(',', '.'));
    return value == null || !value.isFinite ? null : value * stored;
  }
}

/// A part of the body measured on a day.
@HiveType(typeId: 1)
class BodyMeasurement {
  /// Creates a measurement; only the day of [day] counts.
  BodyMeasurement({
    required this.part,
    required this.value,
    required DateTime day,
  }) : day = storedDay(day);

  /// Parses a [BodyMeasurement] from an entry written by [toJson].
  ///
  /// Throws a [FormatException] if anything is missing or invalid.
  factory BodyMeasurement.fromJson(Map<String, dynamic> json) {
    if (json case {
      'date': final String date,
      'part': final String name,
      'value': final num value,
    }) {
      final DateTime? day = parseIsoDay(date);
      final BodyPart? part = BodyPart.values.asNameMap()[name];
      if (day != null && part != null && part.isPossible(value.toDouble())) {
        return BodyMeasurement(part: part, value: value.toDouble(), day: day);
      }
    }
    throw FormatException('Invalid body measurement in backup: $json');
  }

  /// What was measured.
  @HiveField(0)
  final BodyPart part;

  /// The value, in cm or percent.
  @HiveField(1)
  final double value;

  /// The day it was measured.
  @HiveField(2)
  final DateTime day;

  /// Entry of the backup file.
  Map<String, Object> toJson() => <String, Object>{
    'date': isoDay(day),
    'part': part.name,
    'value': value,
  };
}
