import 'package:trale/core/bidi.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';

/// Writes weights in kg in the unit and precision of the user.
extension WeightTexts on TraleNotifier {
  /// The values the user can set.
  RulerGrid get rulerGrid =>
      RulerGrid(unitPrecision.ticksPerStep ?? unit.ticksPerStep);

  /// A weight, such as '81.3 kg'.
  String weightText(
    double weight, {
    bool showUnit = true,
    bool trailingZeros = true,
  }) => isolated(
    unit.weightToString(
      weight,
      unitPrecision,
      showUnit: showUnit,
      trailingZeros: trailingZeros,
    ),
  );

  /// A change with its sign, such as '−0.2 kg'.
  String changeText(double change) =>
      isolated(unit.changeToString(change, unitPrecision));

  /// A difference without its sign, such as '0.2 kg'.
  String distanceText(double difference) =>
      isolated(unit.distanceToString(difference, unitPrecision));

  /// Whether a difference is written as zero.
  bool isShownAsZero(double difference) =>
      unit.isShownAsZero(difference, unitPrecision);

  /// A range, such as '77.2 to 78.8 kg'.
  String rangeText(AppLocalizations l10n, TargetRange range) =>
      l10n.weightRange(
        lower: weightText(range.lower, showUnit: false),
        upper: weightText(range.upper),
      );
}

/// A whole number with its sign, such as '−170'.
String signedText(int number) => isolated(
  number < 0
      ? '\u2212${-number}'
      : number > 0
      ? '+$number'
      : '0',
);
