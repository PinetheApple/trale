import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/big_number.dart';

/// The main number of a page below what it is.
class LabelledNumber extends StatelessWidget {
  /// Creates the number.
  const LabelledNumber({
    required this.label,
    required this.value,
    required this.unit,
    this.size = BigNumberSize.small,
    super.key,
  });

  /// What the number is.
  final String label;

  /// The number, already formatted.
  final String value;

  /// The unit behind it.
  final String unit;

  /// How large the number is.
  final BigNumberSize size;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppLayout.spaceLg,
          AppLayout.spaceSm,
          AppLayout.spaceLg,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            BigNumber(value: value, unit: unit, size: size),
          ],
        ),
      ),
    );
  }
}
