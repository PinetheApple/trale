import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/theme/app_component_themes.dart';
import 'package:trale/theme/app_layout.dart';

/// The buttons below an entry that is changed.
class EditButtons extends StatelessWidget {
  /// Creates the buttons; one that cannot be used right now gets null.
  const EditButtons({required this.onDelete, required this.onSave, super.key});

  /// Deletes the entry.
  final VoidCallback? onDelete;

  /// Stores the change.
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppLayout.spaceSm,
    children: <Widget>[
      Expanded(
        child: FilledButton.icon(
          onPressed: onDelete,
          style: dangerButtonStyle(context),
          icon: const Icon(PhosphorIconsBold.trash),
          label: Text(context.l10n.delete),
        ),
      ),
      Expanded(
        child: FilledButton(onPressed: onSave, child: Text(context.l10n.save)),
      ),
    ],
  );
}
