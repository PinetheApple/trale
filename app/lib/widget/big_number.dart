import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_text_theme.dart';

/// Sizes of a [BigNumber].
enum BigNumberSize {
  /// The main number of a screen.
  large(opticalInset: 6, unitGap: 10),

  /// The number that is being set.
  medium(opticalInset: 0, unitGap: 8),

  /// The main number above a wide chart.
  small(opticalInset: 3, unitGap: 8);

  const BigNumberSize({required this.opticalInset, required this.unitGap});

  /// How far the digits move out so that their edge lines up with the text.
  final double opticalInset;

  /// Distance between the number and its unit.
  final double unitGap;
}

/// A large number with its unit, which shrinks to fit the width.
class BigNumber extends StatelessWidget {
  /// Creates the number [value] with its [unit].
  const BigNumber({
    required this.value,
    required this.unit,
    this.size = BigNumberSize.large,
    this.color,
    super.key,
  });

  /// The number, already formatted.
  final String value;

  /// The unit behind it.
  final String unit;

  /// How large it is.
  final BigNumberSize size;

  /// Colour of the number, by default that of text.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextTheme text = theme.textTheme;
    final (TextStyle number, TextStyle unitStyle) = switch (size) {
      BigNumberSize.large => (text.displayLarge!, text.largeUnit),
      BigNumberSize.medium => (text.displayMedium!, text.unit),
      BigNumberSize.small => (text.displaySmall!, text.unit),
    };
    return MergeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Transform.translate(
          offset: Directionality.of(context) == TextDirection.ltr
              ? Offset(-size.opticalInset, 0)
              : Offset(size.opticalInset, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: size.unitGap,
            children: <Widget>[
              Text(value, style: number.copyWith(color: color)),
              Text(
                unit,
                style: unitStyle.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
