import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/list_rows.dart';

/// Explains how to measure a part of the body once it is tapped.
class MeasuringHelp extends StatefulWidget {
  /// Creates the explanation of [part].
  const MeasuringHelp({required this.part, super.key});

  /// What is measured.
  final BodyPart part;

  @override
  State<MeasuringHelp> createState() => _MeasuringHelpState();
}

class _MeasuringHelpState extends State<MeasuringHelp> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MergeSemantics(
          child: Semantics(
            button: true,
            expanded: _isOpen,
            child: InkWell(
              onTap: () => setState(() => _isOpen = !_isOpen),
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppLayout.rowHeight,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppLayout.spaceLg,
                  vertical: AppLayout.spaceSm,
                ),
                child: Row(
                  spacing: AppLayout.innerRadius,
                  children: <Widget>[
                    Icon(
                      PhosphorIconsRegular.info,
                      size: AppLayout.iconSize,
                      color: theme.colorScheme.primary,
                    ),
                    Expanded(
                      child: Text(
                        l10n.howToMeasure(part: widget.part.name),
                        style: theme.textTheme.rowTitle.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_isOpen) GroupNote(l10n.measureHow(part: widget.part.name)),
      ],
    );
  }
}
