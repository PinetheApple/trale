import 'package:trale/core/constants.dart';

/// A value that looks mistyped, with the one probably meant.
typedef Typo = ({double? suggestion});

/// Factors by which a misplaced decimal point changes a value.
const List<double> _decimalShifts = <double>[0.1, 10, 0.01, 100];

/// Whether [value] looks mistyped, compared with [reference], the entry
/// closest in time; null if it does not.
///
/// It does from [distance] of the reference on, or without one outside the
/// [plausible] values; by default as for a weight in kg.
Typo? findTypo(
  double value, {
  double? reference,
  ({double min, double max}) plausible = plausibleWeightKg,
  double distance = typoDistance,
}) {
  bool isPlausible(double candidate) =>
      candidate >= plausible.min && candidate <= plausible.max;

  final bool Function(double candidate) isLikely;
  if (reference == null) {
    if (isPlausible(value)) {
      return null;
    }
    isLikely = isPlausible;
  } else {
    double offBy(double other) => (other / reference - 1).abs();
    if (offBy(value) <= distance) {
      return null;
    }
    isLikely = (double candidate) => offBy(candidate) <= typoMatchDistance;
  }
  return (
    suggestion: _decimalShifts
        .map((double shift) => value * shift)
        .where(isLikely)
        .firstOrNull,
  );
}
