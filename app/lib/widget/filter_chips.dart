import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/theme/app_layout.dart';

/// One of a few filters, the one in use with a check.
class FilterChips<T> extends StatelessWidget {
  /// Creates the chips.
  const FilterChips({
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    super.key,
  });

  /// The filters from start to end.
  final List<T> options;

  /// The filter in use.
  final T selected;

  /// Name of a filter.
  final String Function(T option) labelOf;

  /// Called with the filter that was tapped.
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppLayout.spaceSm,
    runSpacing: AppLayout.spaceSm,
    children: <Widget>[for (final T option in options) _chip(context, option)],
  );

  Widget _chip(BuildContext context, T option) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isSelected = option == selected;
    final Color color = isSelected
        ? colors.onPrimaryContainer
        : colors.onSurface;
    final BorderRadius corners = BorderRadius.circular(AppLayout.controlRadius);
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: isSelected
            ? colors.primaryContainer
            : colors.surfaceContainerHighest,
        borderRadius: corners,
        child: InkWell(
          onTap: () => onSelected(option),
          borderRadius: corners,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppLayout.touchTarget),
            padding: const EdgeInsets.symmetric(
              horizontal: AppLayout.fieldPadding,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppLayout.spaceSm,
              children: <Widget>[
                if (isSelected)
                  Icon(
                    PhosphorIconsBold.check,
                    size: AppLayout.chevronSize,
                    color: color,
                    // Phosphor would mirror it for right-to-left text.
                    textDirection: TextDirection.ltr,
                  ),
                Flexible(
                  child: Text(
                    labelOf(option),
                    style: theme.textTheme.titleSmall!.copyWith(color: color),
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
