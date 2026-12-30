import 'package:ml_linalg/vector.dart';

/// Finds the ends of a [Vector].
extension VectorStats on Vector {
  /// get index of max value in vector
  int argmax() {
    int maxIndex = 0;
    for (int i = 1; i < length; i++) {
      if (this[i] > this[maxIndex]) {
        maxIndex = i;
      }
    }
    return maxIndex;
  }

  /// get index of min value in vector
  int argmin() {
    int minIndex = 0;
    for (int i = 1; i < length; i++) {
      if (this[i] <= this[minIndex]) {
        minIndex = i;
      }
    }
    return minIndex;
  }
}
