import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';

/// A notice in a box: what it is about, and what it means.
class InfoBox extends StatelessWidget {
  /// Creates the box; [isError] says that something went wrong.
  const InfoBox({
    required this.title,
    required this.text,
    this.icon = PhosphorIconsRegular.warning,
    this.isError = false,
    super.key,
  });

  /// What the notice is about.
  final String title;

  /// What it means.
  final String text;

  /// Icon at the start.
  final IconData icon;

  /// Whether something went wrong.
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final Color color = isError ? colors.onErrorContainer : colors.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.spaceLg,
        vertical: AppLayout.spaceSm,
      ),
      child: Semantics(
        liveRegion: isError,
        child: Container(
          padding: const EdgeInsets.all(AppLayout.fieldPadding),
          decoration: BoxDecoration(
            color: isError
                ? colors.errorContainer
                : colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppLayout.controlRadius),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppLayout.spaceMd,
            children: <Widget>[
              Icon(icon, size: AppLayout.iconSize, color: color),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: theme.textTheme.titleMedium!.copyWith(
                        color: color,
                      ),
                    ),
                    Text(
                      text,
                      style: theme.textTheme.message.copyWith(color: color),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
