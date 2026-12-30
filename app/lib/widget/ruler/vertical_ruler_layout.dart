import 'dart:math';

/// Distances between the ticks of a vertical ruler, in hundredths, as whole
/// numbers keep them exact.
enum RulerScale {
  /// A tick every 0.05 and a number every 0.2, for a part of a stone.
  spreadTwentieths(5, 10, 20, minUnitExtent: 500),

  /// A tick every 0.1 and a number every 0.2.
  spreadTenths(10, 20, 20, minUnitExtent: 500),

  /// A tick every 0.05 and a number every 0.5.
  wideTwentieths(5, 10, 50, minUnitExtent: 250),

  /// A tick every 0.1 and a number every 0.5.
  wideTenths(10, 50, 50, minUnitExtent: 250),

  /// A tick every 0.05.
  twentieths(5, 50, 100),

  /// A tick every 0.1.
  tenths(10, 50, 100),

  /// A tick every 0.2.
  fifths(20, 100, 100),

  /// A tick every 0.5.
  halves(50, 100, 500),

  /// A tick at every whole number.
  ones(100, 500, 1000),

  /// A tick every 5.
  fives(500, 1000, 5000),

  /// A tick every 10.
  tens(1000, 5000, 10000);

  const RulerScale(
    this.minor,
    this.medium,
    this.major, {
    this.minUnitExtent = 0,
  });

  /// The finest scale of a grid of [ticksPerStep] whose ticks are at least
  /// [minSpacing] apart when a whole number takes [unitExtent].
  factory RulerScale.fitting({
    required double unitExtent,
    required int ticksPerStep,
    required double minSpacing,
  }) => values.firstWhere(
    (RulerScale scale) =>
        unitExtent >= scale.minUnitExtent &&
        scale.minor * ticksPerStep >= hundredths &&
        scale.minor * unitExtent / hundredths >= minSpacing,
    orElse: () => values.last,
  );

  /// Hundredths in a whole number.
  static const int hundredths = 100;

  /// Distance between two ticks.
  final int minor;

  /// Distance between two longer ticks.
  final int medium;

  /// Distance between two ticks with a number.
  final int major;

  /// Length of a whole number from which the scale is used, as whole numbers
  /// alone could leave the ruler without any.
  final double minUnitExtent;

  /// Writes the number of the tick at [mark].
  String format(int mark) =>
      (mark / hundredths).toStringAsFixed(major % hundredths == 0 ? 0 : 1);
}

/// The multiples of [step] from [min] to [max], all but the ends in
/// hundredths.
Iterable<int> rulerMarks({
  required double min,
  required double max,
  required int step,
}) sync* {
  final int last = (max * RulerScale.hundredths).round();
  for (
    int mark = (min * RulerScale.hundredths / step).ceil() * step;
    mark <= last;
    mark += step
  ) {
    yield mark;
  }
}

/// Places the notes of a vertical ruler beside its pointer.
///
/// [notes] and [pointer] are the centres the labels would like to have, with
/// zero at the top. A note moves away from the pointer until nothing overlaps
/// and to its other side where the ruler, [height] long, ends. The result has
/// the centre of every note, or null for one that has no room at all.
List<double?> placeRulerNotes({
  required double pointer,
  required List<double> notes,
  required double pointerHeight,
  required double noteHeight,
  required double height,
}) {
  final List<double?> placed = List<double?>.filled(notes.length, null);
  final List<int> above = <int>[
    for (int i = 0; i < notes.length; i++)
      if (notes[i] <= pointer) i,
  ]..sort((int a, int b) => notes[b].compareTo(notes[a]));
  final List<int> below = <int>[
    for (int i = 0; i < notes.length; i++)
      if (notes[i] > pointer) i,
  ]..sort((int a, int b) => notes[a].compareTo(notes[b]));

  double top = pointer - pointerHeight / 2;
  double bottom = pointer + pointerHeight / 2;

  bool placeAbove(int i) {
    final double centre = min(notes[i], top - noteHeight / 2);
    if (centre < noteHeight / 2) {
      return false;
    }
    placed[i] = centre;
    top = centre - noteHeight / 2;
    return true;
  }

  bool placeBelow(int i) {
    final double centre = max(notes[i], bottom + noteHeight / 2);
    if (centre > height - noteHeight / 2) {
      return false;
    }
    placed[i] = centre;
    bottom = centre + noteHeight / 2;
    return true;
  }

  final List<int> noRoomAbove = <int>[
    for (final int i in above)
      if (!placeAbove(i)) i,
  ];
  for (final int i in <int>[...noRoomAbove, ...below]) {
    if (!placeBelow(i) && !noRoomAbove.contains(i)) {
      placeAbove(i);
    }
  }
  return placed;
}
