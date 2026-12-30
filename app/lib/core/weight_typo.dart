import 'package:trale/core/constants.dart';

/// A weight that looks mistyped, with the one probably meant in kg.
typedef WeightTypo = ({double? suggestion});

/// Factors by which a misplaced decimal point changes a weight.
const List<double> _decimalShifts = <double>[0.1, 10, 0.01, 100];

/// Whether [weight] looks mistyped, compared with [reference], the entry
/// closest in time; null if it does not. Both are in kg.
WeightTypo? findWeightTypo(double weight, {double? reference}) {
  final bool Function(double candidate) isLikely;
  if (reference == null) {
    if (_isPlausible(weight)) {
      return null;
    }
    isLikely = _isPlausible;
  } else {
    double distance(double other) => (other / reference - 1).abs();
    if (distance(weight) <= typoDistance) {
      return null;
    }
    isLikely = (double candidate) => distance(candidate) <= typoMatchDistance;
  }
  return (
    suggestion: _decimalShifts
        .map((double shift) => weight * shift)
        .where(isLikely)
        .firstOrNull,
  );
}

bool _isPlausible(double weight) =>
    weight >= plausibleWeightKg.min && weight <= plausibleWeightKg.max;
