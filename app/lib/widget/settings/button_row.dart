import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';

/// Buttons side by side, or below each other at a large text size.
class ButtonRow extends StatelessWidget {
  /// Creates the row.
  const ButtonRow({required this.children, super.key});

  /// The buttons from start to end.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final bool isStacked =
        MediaQuery.textScalerOf(context).scale(1) >= AppLayout.stackedTextScale;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.spaceLg,
        vertical: AppLayout.spaceSm,
      ),
      child: isStacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppLayout.spaceSm,
              children: children,
            )
          : Row(
              spacing: AppLayout.spaceSm,
              children: <Widget>[
                for (final Widget child in children) Expanded(child: child),
              ],
            ),
    );
  }
}
