import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/body/body_texts.dart';

/// A row to type one measurement of the body.
class MeasurementField extends StatelessWidget {
  /// Creates the row of [part].
  const MeasurementField({
    required this.part,
    required this.controller,
    required this.hint,
    required this.isImpossible,
    required this.isLast,
    required this.onChanged,
    super.key,
  });

  /// What is measured.
  final BodyPart part;

  /// Holds the text of the field.
  final TextEditingController controller;

  /// The value before, null if there is none.
  final String? hint;

  /// Whether the value cannot be right.
  final bool isImpossible;

  /// Whether no field follows.
  final bool isLast;

  /// Called when the text changes.
  final VoidCallback onChanged;

  /// Most digits before the decimals.
  static const int _digits = 3;

  /// What an empty field shows.
  static const String _empty = '\u2013';

  @override
  Widget build(BuildContext context) {
    final bool isStacked =
        MediaQuery.textScalerOf(context).scale(1) >= AppLayout.stackedTextScale;
    final BodyUnit unit = Provider.of<TraleNotifier>(context).bodyUnit(part);
    final Widget field = SizedBox(
      width: MediaQuery.textScalerOf(context).scale(BodyLayout.fieldWidth),
      child: _field(context, unit),
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppLayout.spaceLg,
          vertical: AppLayout.rowPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (isStacked) ...<Widget>[
              _texts(context),
              Align(alignment: AlignmentDirectional.centerEnd, child: field),
            ] else
              Row(
                spacing: AppLayout.spaceMd,
                children: <Widget>[
                  Expanded(child: _texts(context)),
                  field,
                ],
              ),
            if (isImpossible) _error(context),
          ],
        ),
      ),
    );
  }

  Widget _texts(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(part.title(context.l10n), style: theme.textTheme.rowTitle),
        if (hint case final String hint)
          Text(
            hint,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }

  Widget _field(BuildContext context, BodyUnit unit) {
    final ThemeData theme = Theme.of(context);
    final RegExp allowed = RegExp(
      '^\\d{0,$_digits}([.,]\\d{0,${unit.decimals.most}})?\$',
    );
    return Directionality(
      // A number goes before its unit in every language.
      textDirection: TextDirection.ltr,
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
        inputFormatters: <TextInputFormatter>[
          TextInputFormatter.withFunction(
            (TextEditingValue before, TextEditingValue after) =>
                allowed.hasMatch(after.text) ? after : before,
          ),
        ],
        textAlign: TextAlign.end,
        style: theme.textTheme.titleMedium,
        decoration: InputDecoration(
          hintText: _empty,
          suffixText: ' ${unit.symbol}',
          suffixStyle: theme.textTheme.bodyMedium!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          // For its border: the text below has the width of the row.
          error: isImpossible ? const SizedBox.shrink() : null,
          // Shows the unit in an empty field too.
          floatingLabelBehavior: FloatingLabelBehavior.always,
        ),
      ),
    );
  }

  Widget _error(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppLayout.spaceXs),
    child: Semantics(
      liveRegion: true,
      child: Text(
        context.l10n.measurementLimit(
          limit: Provider.of<TraleNotifier>(context).bodyLimit(part),
        ),
        style: Theme.of(context).textTheme.bodyMedium!.copyWith(
          color: Theme.of(context).colorScheme.error,
        ),
      ),
    ),
  );
}
