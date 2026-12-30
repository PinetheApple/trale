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

  /// The weight in kg closest to [weight] that the user can set.
  double onGrid(double weight) =>
      rulerGrid.valueOf(rulerGrid.indexOf(weight / unit.scaling)) *
      unit.scaling;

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

  /// A change with its sign, such as '−0.2 kg', with one more decimal for one
  /// close to zero if [showSmall].
  String changeText(
    double change, {
    bool showUnit = true,
    bool showSmall = false,
  }) => isolated(
    unit.changeToString(
      change,
      unitPrecision,
      showUnit: showUnit,
      showSmall: showSmall,
    ),
  );

  /// A difference without its sign, such as '0.2 kg'.
  String distanceText(double difference) =>
      isolated(unit.distanceToString(difference, unitPrecision));

  /// A pace in kg a week, such as '0.35 kg', finer than weights are.
  String paceText(double pace) => isolated('${_paceNumber(pace)} ${unit.name}');

  /// A pace in kg a week with its sign, such as '−0.35 kg'.
  String signedPaceText(double pace) {
    final String sign = double.parse(_paceNumber(pace)) == 0
        ? ''
        : pace < 0
        ? '\u2212'
        : '+';
    return isolated('$sign${_paceNumber(pace)} ${unit.name}');
  }

  String _paceNumber(double pace) =>
      (pace.abs() / unit.scaling).toStringAsFixed(_paceDecimals);

  static const int _paceDecimals = 2;

  /// How [weight] compares with [other], such as '0.3 kg above', null while
  /// both are written the same.
  String? comparedText(AppLocalizations l10n, double weight, double other) {
    final double difference = weight - other;
    if (isShownAsZero(difference)) {
      return null;
    }
    final String size = distanceText(difference);
    return difference > 0
        ? l10n.weightAbove(weight: size)
        : l10n.weightBelow(weight: size);
  }

  /// How far readings are on either side, such as '±0.4 kg'.
  String swingText(double deviation) =>
      isolated('±${unit.distanceToString(deviation, unitPrecision)}');

  /// Whether a difference is written as zero.
  bool isShownAsZero(double difference) =>
      unit.isShownAsZero(difference, unitPrecision);

  /// A height in cm, such as '178 cm' or '5'10"'.
  String heightText(double height) => isolated(switch (heightUnit) {
    TraleUnitHeight.metric =>
      '${heightUnit.heightToString(height)} ${heightUnit.suffixText}',
    TraleUnitHeight.imperial => heightUnit.heightToString(height),
  });

  /// The goal by its weight, such as 'Goal, 78 kg'; null without one.
  String? goalTitle(AppLocalizations l10n) {
    final double? target = effectiveTargetWeight;
    return target == null
        ? null
        : l10n.goalRow(
            weight: weightGoal == WeightGoal.maintain
                ? rangeText(l10n, weightGoal.range(target))
                : weightText(target, trailingZeros: false),
          );
  }

  /// A range, such as '77.2 to 78.8 kg'.
  String rangeText(AppLocalizations l10n, TargetRange range) =>
      l10n.weightRange(
        lower: weightText(range.lower, showUnit: false),
        upper: weightText(range.upper),
      );
}

/// A share without its sign, such as '0.4%'.
String percentText(double percent) =>
    isolated('${percent.abs().toStringAsFixed(1)}%');

/// A share without decimals, such as '66%'.
String wholePercentText(double percent) => isolated('${percent.round()}%');

/// A whole number with its sign, such as '−170'.
String signedText(int number) => isolated(
  number < 0
      ? '\u2212${-number}'
      : number > 0
      ? '+$number'
      : '0',
);
