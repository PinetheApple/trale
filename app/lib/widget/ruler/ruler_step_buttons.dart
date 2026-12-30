import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';

/// The buttons below a ruler that move its value by one tick.
class RulerStepButtons extends StatelessWidget {
  /// Creates the buttons for [value] on [grid].
  const RulerStepButtons({
    required this.value,
    required this.grid,
    required this.onStep,
    super.key,
  });

  /// The value now, as the ruler ends at zero.
  final double value;

  /// The values that can be set.
  final RulerGrid grid;

  /// Called with -1 or 1, the ticks to move by; see [RulerGrid.step]. Not with
  /// a value, as two quick taps may come before the next build.
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppLayout.spaceSm,
      children: <Widget>[
        _button(
          icon: PhosphorIconsBold.minus,
          tooltip: context.l10n.decreaseWeight,
          onPressed: grid.indexOf(value) > 0 ? () => onStep(-1) : null,
        ),
        _button(
          icon: PhosphorIconsBold.plus,
          tooltip: context.l10n.increaseWeight,
          onPressed: () => onStep(1),
        ),
      ],
    );
  }

  Widget _button({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) => Expanded(
    child: Tooltip(
      message: tooltip,
      child: ElevatedButton(
        onPressed: onPressed,
        style: const ButtonStyle(
          minimumSize: WidgetStatePropertyAll<Size>(
            Size(AppLayout.touchTarget, AppLayout.fieldHeight),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppLayout.spaceSm,
          children: <Widget>[
            Icon(icon, size: AppLayout.buttonIconSize),
            Flexible(child: Text(grid.format(grid.valueOf(1)))),
          ],
        ),
      ),
    ),
  );
}
