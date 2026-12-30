import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/theme/app_layout.dart';

/// Says why a screen is empty, with a button for what to do about it unless
/// the screen beside has one.
class EmptyState extends StatelessWidget {
  /// Creates the texts and the button.
  const EmptyState({
    required this.title,
    required this.text,
    this.buttonLabel,
    this.onPressed,
    super.key,
  });

  /// What will be here.
  final String title;

  /// How it gets here.
  final String text;

  /// Text of the button.
  final String? buttonLabel;

  /// Called when the button is tapped.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppLayout.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppLayout.rowPadding,
        children: <Widget>[
          Text(title, style: textTheme.titleMedium),
          Text(text, style: textTheme.bodyLarge),
          if (buttonLabel case final String label)
            Padding(
              padding: const EdgeInsets.only(top: AppLayout.rowPadding),
              child: FilledButton.icon(
                onPressed: onPressed,
                icon: const Icon(PhosphorIconsBold.plus),
                label: Text(label),
              ),
            ),
        ],
      ),
    );
  }
}
