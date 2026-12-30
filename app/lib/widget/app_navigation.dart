import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/theme/app_layout.dart';

/// A page of the navigation.
@immutable
class AppDestination {
  /// Creates a destination.
  const AppDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  /// Icon while another page is open.
  final IconData icon;

  /// Icon while this page is open.
  final IconData selectedIcon;

  /// Name of the page.
  final String label;
}

/// Bottom bar with the pages and the Log button in their middle.
class AppNavigationBar extends StatelessWidget {
  /// Creates the bar.
  const AppNavigationBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.logLabel,
    required this.onLog,
    super.key,
  });

  /// The pages from start to end.
  final List<AppDestination> destinations;

  /// The open page.
  final int selectedIndex;

  /// Called with the page that was tapped.
  final ValueChanged<int> onSelected;

  /// Text of the Log button.
  final String logLabel;

  /// Called when the Log button is tapped.
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final List<Widget> entries = _entries(
      destinations,
      selectedIndex,
      onSelected,
    );
    final int middle = (entries.length / 2).ceil();
    return _Surface(
      border: (BorderSide side) => Border(top: side),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AppLayout.navigationBarHeight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppLayout.rowPadding,
              0,
              AppLayout.rowPadding,
              AppLayout.spaceSm,
            ),
            child: Row(
              children: <Widget>[
                // Equal halves keep the button in the middle.
                Expanded(child: _half(entries.take(middle))),
                _LogButton(
                  size: AppLayout.logButtonSize,
                  label: logLabel,
                  onPressed: onLog,
                ),
                Expanded(child: _half(entries.skip(middle))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _half(Iterable<Widget> entries) => Row(
    children: <Widget>[
      for (final Widget entry in entries) Expanded(child: entry),
    ],
  );
}

/// The same navigation at the side of wide windows, the Log button on top.
class AppNavigationRail extends StatelessWidget {
  /// Creates the rail.
  const AppNavigationRail({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.logLabel,
    required this.onLog,
    super.key,
  });

  /// The pages from top to bottom.
  final List<AppDestination> destinations;

  /// The open page.
  final int selectedIndex;

  /// Called with the page that was tapped.
  final ValueChanged<int> onSelected;

  /// Text of the Log button.
  final String logLabel;

  /// Called when the Log button is tapped.
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) => _Surface(
    border: (BorderSide side) => BorderDirectional(end: side),
    child: SafeArea(
      right: Directionality.of(context) == TextDirection.rtl,
      left: Directionality.of(context) == TextDirection.ltr,
      child: SizedBox(
        width: AppLayout.navigationRailWidth,
        height: double.infinity,
        // Scrolls in low windows.
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppLayout.spaceLg),
          child: Column(
            spacing: AppLayout.spaceMd,
            children: <Widget>[
              _LogButton(
                size: AppLayout.railLogButtonSize,
                label: logLabel,
                onPressed: onLog,
              ),
              ..._entries(destinations, selectedIndex, onSelected),
            ],
          ),
        ),
      ),
    ),
  );
}

List<Widget> _entries(
  List<AppDestination> destinations,
  int selectedIndex,
  ValueChanged<int> onSelected,
) => <Widget>[
  for (final (int index, AppDestination destination) in destinations.indexed)
    _Entry(
      destination: destination,
      selected: index == selectedIndex,
      onTap: () => onSelected(index),
    ),
];

class _Surface extends StatelessWidget {
  const _Surface({required this.border, required this.child});

  final BoxBorder Function(BorderSide side) border;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: theme.navigationBarTheme.backgroundColor,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: border(BorderSide(color: theme.colorScheme.outlineVariant)),
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: AppLayout.navigationMaxTextScale,
          child: child,
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final AppDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    final TextStyle style = selected
        ? theme.textTheme.labelMediumEmphasized!
        : theme.textTheme.labelMedium!;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(AppLayout.controlRadius),
          ),
        ),
        child: SizedBox.fromSize(
          size: AppLayout.destinationSize,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppLayout.spaceXs,
            children: <Widget>[
              Icon(
                selected ? destination.selectedIcon : destination.icon,
                size: AppLayout.iconSize,
                color: color,
              ),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogButton extends StatelessWidget {
  const _LogButton({
    required this.size,
    required this.label,
    required this.onPressed,
  });

  final Size size;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: ButtonStyle(
      fixedSize: WidgetStatePropertyAll<Size>(size),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: AppLayout.spaceSm),
      ),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        spacing: AppLayout.rowPadding,
        children: <Widget>[const Icon(PhosphorIconsBold.plus), Text(label)],
      ),
    ),
  );
}
