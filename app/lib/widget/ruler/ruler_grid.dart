import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// The values a ruler can point at: [ticksPerStep] between two whole numbers.
@immutable
class RulerGrid {
  /// Creates a grid of [ticksPerStep] ticks per whole number.
  const RulerGrid(this.ticksPerStep);

  /// Ticks between two whole numbers.
  final int ticksPerStep;

  /// Ticks between two longer ticks.
  static const int _mediumTick = 5;

  /// The tick closest to [value].
  int indexOf(double value) => (value * ticksPerStep).round();

  /// The value of the tick [index].
  double valueOf(int index) => index / ticksPerStep;

  /// The value [ticks] from [value], not below zero, where the ruler starts.
  double step(double value, int ticks) =>
      valueOf(max(0, indexOf(value) + ticks));

  /// Whether the tick [index] is a whole number.
  bool isMajor(int index) => index % ticksPerStep == 0;

  /// Whether the tick [index] is drawn longer than its neighbours.
  bool isMedium(int index) => index % _mediumTick == 0;

  /// Decimals needed to write every value of the grid.
  int get decimals {
    int decimals = 0;
    for (int scale = 1; scale < ticksPerStep; scale *= 10) {
      decimals++;
    }
    return decimals;
  }

  /// The tick closest to [value], with the decimals of the grid.
  String format(double value) =>
      valueOf(indexOf(value)).toStringAsFixed(decimals);

  @override
  bool operator ==(Object other) =>
      other is RulerGrid && other.ticksPerStep == ticksPerStep;

  @override
  int get hashCode => ticksPerStep.hashCode;
}
