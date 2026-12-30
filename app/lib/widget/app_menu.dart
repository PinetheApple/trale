import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';

/// A menu whose end lines up with the end of what opens it.
class AppMenu extends StatelessWidget {
  /// Creates the menu, [endInset] away from the end of what [builder] builds.
  const AppMenu({
    required this.children,
    required this.builder,
    this.endInset = 0,
    super.key,
  });

  /// The entries from top to bottom, usually [MenuItemButton]s.
  final List<Widget> children;

  /// Builds what opens the menu.
  final Widget Function(BuildContext context, MenuController menu) builder;

  /// Distance from the end of what opens the menu.
  final double endInset;

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.textScalerOf(context)
        .scale(AppLayout.menuWidth)
        .clamp(
          AppLayout.menuWidth,
          MediaQuery.sizeOf(context).width - 2 * AppLayout.spaceLg,
        );
    return MenuAnchor(
      style: Theme.of(
        context,
      ).menuTheme.style!.copyWith(alignment: AlignmentDirectional.bottomEnd),
      // Measured from the start of the menu.
      alignmentOffset: Offset(-width - endInset, 0),
      menuChildren: <Widget>[
        for (final Widget child in children)
          SizedBox(width: width - 2 * AppLayout.spaceXs, child: child),
      ],
      builder: (BuildContext context, MenuController menu, _) =>
          builder(context, menu),
    );
  }
}
