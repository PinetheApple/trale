import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/list_rows.dart';

/// A row whose value is chosen from a menu.
class MenuRow<T> extends StatelessWidget {
  /// Creates the row.
  const MenuRow({
    required this.title,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    super.key,
  });

  /// What is chosen.
  final String title;

  /// The options from top to bottom.
  final List<T> options;

  /// The option in use.
  final T selected;

  /// Name of an option.
  final String Function(T option) labelOf;

  /// Called with the option that was chosen.
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    alignmentOffset: const Offset(AppLayout.spaceLg, 0),
    menuChildren: <Widget>[
      for (final T option in options) _item(context, option),
    ],
    builder: (BuildContext context, MenuController menu, _) => Semantics(
      expanded: menu.isOpen,
      child: AppListRow(
        title: title,
        value: labelOf(selected),
        onTap: () => menu.isOpen ? menu.close() : menu.open(),
        trailing: Icon(
          PhosphorIconsRegular.caretDown,
          size: AppLayout.chevronSize,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );

  Widget _item(BuildContext context, T option) {
    final ThemeData theme = Theme.of(context);
    final bool isSelected = option == selected;
    return Semantics(
      checked: isSelected,
      child: MenuItemButton(
        style: MenuItemButton.styleFrom(
          minimumSize: const Size(0, AppLayout.touchTarget),
          backgroundColor: isSelected
              ? theme.colorScheme.primaryContainer
              : null,
          foregroundColor: isSelected
              ? theme.colorScheme.onPrimaryContainer
              : theme.colorScheme.onSurface,
          textStyle: isSelected
              ? theme.textTheme.titleMedium
              : theme.textTheme.bodyLarge,
        ),
        trailingIcon: isSelected
            ? Icon(
                PhosphorIconsBold.check,
                size: AppLayout.iconSize,
                color: theme.colorScheme.onPrimaryContainer,
              )
            : null,
        onPressed: () => onSelected(option),
        child: Text(labelOf(option)),
      ),
    );
  }
}
