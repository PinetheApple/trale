import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';

/// Rows below an optional title, a hairline between them.
class RowGroup extends StatelessWidget {
  /// Creates a group of [children], which are usually [AppListRow]s.
  const RowGroup({required this.children, this.title, super.key});

  /// Title of the group.
  final String? title;

  /// The rows.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      if (title case final String title) GroupTitle(title),
      for (final (int index, Widget row) in children.indexed) ...<Widget>[
        if (index > 0)
          const Divider(
            indent: AppLayout.spaceLg,
            endIndent: AppLayout.spaceLg,
          ),
        row,
      ],
    ],
  );
}

/// Title above a group of rows.
class GroupTitle extends StatelessWidget {
  /// Creates the title.
  const GroupTitle(this.title, {super.key});

  /// The text.
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppLayout.spaceLg,
      AppLayout.spaceLg,
      AppLayout.spaceLg,
      AppLayout.spaceXs,
    ),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall!.copyWith(
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    ),
  );
}

/// An explanation below a title or a group of rows.
class GroupNote extends StatelessWidget {
  /// Creates the note.
  const GroupNote(this.text, {super.key});

  /// The text.
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppLayout.spaceLg,
      vertical: AppLayout.spaceSm,
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium!.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// A row of a list: what it is at the start, its value at the end.
class AppListRow extends StatelessWidget {
  /// Creates a row, which cannot be tapped without [onTap].
  const AppListRow({
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.value,
    this.trailing,
    this.onTap,
    this.showChevron = false,
    this.enabled = true,
    this.isSelected = false,
    this.destructive = false,
    super.key,
  });

  /// What the row is about.
  final String title;

  /// Explanation below the title.
  final String? subtitle;

  /// Icon at the start.
  final IconData? icon;

  /// Control at the start, such as a radio button.
  final Widget? leading;

  /// Value at the end.
  final String? value;

  /// Control at the end, such as a switch.
  final Widget? trailing;

  /// Called when the row is tapped.
  final VoidCallback? onTap;

  /// Whether a chevron says that the row opens something.
  final bool showChevron;

  /// Whether the row can be used right now.
  final bool enabled;

  /// Whether the page the row opens shows beside it.
  final bool isSelected;

  /// Whether the row deletes something.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: onTap != null && trailing == null && leading == null,
        enabled: enabled,
        selected: isSelected,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Opacity(
            opacity: enabled ? 1 : AppLayout.disabledOpacity,
            child: Ink(
              color: isSelected ? colors.primaryContainer : null,
              child: _content(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppLayout.rowHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppLayout.spaceLg,
          vertical: AppLayout.rowPadding,
        ),
        child: Row(
          spacing: AppLayout.spaceMd,
          children: <Widget>[
            ?leading,
            if (icon != null)
              Icon(
                icon,
                size: AppLayout.iconSize,
                color: destructive ? colors.error : colors.onSurfaceVariant,
              ),
            Expanded(child: _text(context)),
            ?trailing,
            if (showChevron)
              // Phosphor mirrors it for right-to-left text.
              Icon(
                PhosphorIconsRegular.caretRight,
                size: AppLayout.chevronSize,
                color: colors.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }

  Widget _text(BuildContext context) {
    final String? value = this.value;
    if (value == null) {
      return _titles(context);
    }
    final TextStyle style = Theme.of(context).textTheme.titleMedium!;
    if (MediaQuery.textScalerOf(context).scale(1) >=
        AppLayout.stackedTextScale) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _titles(context),
          Text(value, style: style),
        ],
      );
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) => Row(
        spacing: AppLayout.spaceMd,
        children: <Widget>[
          Expanded(child: _titles(context)),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: constraints.maxWidth * AppLayout.maxValueWidth,
            ),
            child: Text(value, style: style, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }

  Widget _titles(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: theme.textTheme.rowTitle.copyWith(
            color: destructive ? theme.colorScheme.error : null,
          ),
        ),
        if (subtitle case final String subtitle)
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
