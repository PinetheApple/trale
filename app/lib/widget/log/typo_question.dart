import 'package:material_ui/material_ui.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/typo.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';

/// The question about a value [shown] with its unit that [typo] is about.
///
/// [reference] is what it was compared with, null if there is none to name.
String typoText(
  AppLocalizations l10n,
  Typo typo, {
  required String shown,
  required String? reference,
  required String Function(double value) format,
}) => switch ((typo.suggestion, reference)) {
  (final double suggestion, _) => l10n.typoMeant(
    weight: shown,
    suggestion: format(suggestion),
  ),
  (null, final String reference) => l10n.typoFar(
    weight: shown,
    reference: reference,
  ),
  (null, null) => l10n.typoFirst(weight: shown),
};

/// Asks about an unlikely value; both answers store an entry or go back.
class TypoQuestion extends StatelessWidget {
  /// Creates the question about [value].
  const TypoQuestion({
    required this.value,
    required this.shown,
    required this.typo,
    required this.reference,
    required this.format,
    required this.onKeep,
    required this.onUse,
    required this.onChange,
    super.key,
  });

  /// The unlikely value, as it is stored.
  final double value;

  /// The value as the question names it, with its unit.
  final String shown;

  /// What was probably meant.
  final Typo typo;

  /// The value it was compared with, with its unit; null if there is none to
  /// name.
  final String? reference;

  /// Writes a stored value without its unit.
  final String Function(double value) format;

  /// Stores the value as it is; null while something is being stored.
  final VoidCallback? onKeep;

  /// Stores the suggested value.
  final ValueChanged<double> onUse;

  /// Goes back to the value.
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final double? suggestion = typo.suggestion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppLayout.fieldPadding,
      children: <Widget>[
        Semantics(
          liveRegion: true,
          child: Text(
            typoText(
              l10n,
              typo,
              shown: shown,
              reference: reference,
              format: format,
            ),
            style: Theme.of(
              context,
            ).textTheme.sentence.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        Row(
          spacing: AppLayout.spaceSm,
          children: <Widget>[
            Expanded(
              child: ElevatedButton(
                onPressed: onKeep,
                child: Text(l10n.keepWeight(weight: format(value))),
              ),
            ),
            Expanded(
              child: FilledButton(
                onPressed: onKeep == null
                    ? null
                    : suggestion == null
                    ? onChange
                    : () => onUse(suggestion),
                child: Text(
                  suggestion == null
                      ? l10n.changeIt
                      : l10n.useWeight(weight: format(suggestion)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
