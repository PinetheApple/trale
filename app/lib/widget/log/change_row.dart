import 'package:material_ui/material_ui.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/theme/app_layout.dart';

/// A value of an entry with a word that says it can be changed.
class ChangeRow extends StatelessWidget {
  /// Creates the row.
  const ChangeRow({
    required this.icon,
    required this.value,
    required this.onTap,
    super.key,
  });

  /// Icon at the start.
  final IconData icon;

  /// The value now.
  final String value;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppLayout.touchTarget),
            padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
            child: Row(
              spacing: AppLayout.innerRadius,
              children: <Widget>[
                Icon(icon, size: AppLayout.iconSize),
                Expanded(child: Text(value, style: theme.textTheme.bodyLarge)),
                Text(
                  context.l10n.changeAction,
                  style: theme.textTheme.titleSmall!.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
