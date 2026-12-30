import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/theme/app_layout.dart';

/// Header of a page: its title, and actions at the end.
class AppHeader extends StatelessWidget {
  /// Creates the header.
  const AppHeader({
    required this.title,
    this.onBack,
    this.isClosed = false,
    this.actions = const <Widget>[],
    super.key,
  });

  /// Title of the page.
  final String title;

  /// Called by the back button, which pages opened from another one have.
  final VoidCallback? onBack;

  /// Whether that button closes the page instead of going back.
  final bool isClosed;

  /// Buttons at the end, such as a [ProfileButton].
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppLayout.headerHeight),
    child: Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        onBack == null ? AppLayout.spaceLg : AppLayout.spaceSm,
        AppLayout.spaceSm,
        AppLayout.spaceMd,
        AppLayout.spaceXs,
      ),
      child: Row(
        spacing: AppLayout.spaceXs,
        children: <Widget>[
          if (onBack != null)
            IconButton(
              onPressed: onBack,
              tooltip: isClosed
                  ? MaterialLocalizations.of(context).closeButtonTooltip
                  : MaterialLocalizations.of(context).backButtonTooltip,
              color: Theme.of(context).colorScheme.onSurface,
              // Phosphor mirrors it for right-to-left text.
              icon: Icon(
                isClosed ? PhosphorIconsRegular.x : PhosphorIconsBold.caretLeft,
              ),
            ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
          ...actions,
        ],
      ),
    ),
  );
}

/// Opens the settings; shows the first letter of the user's name.
class ProfileButton extends StatelessWidget {
  /// Creates the button for the user called [name], which may be empty.
  const ProfileButton({required this.name, required this.onPressed, super.key});

  /// Name of the user.
  final String name;

  /// Called when the button is tapped.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String initial = name.trim().characters.take(1).toUpperCase().string;
    return IconButton(
      onPressed: onPressed,
      tooltip: context.l10n.settings,
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerHighest,
        foregroundColor: colors.onSurface,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppLayout.profileRadius),
        ),
      ),
      icon: initial.isEmpty
          ? const Icon(PhosphorIconsRegular.user)
          : ExcludeSemantics(
              child: Text(
                initial,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
    );
  }
}
