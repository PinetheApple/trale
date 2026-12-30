import 'package:material_ui/material_ui.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_typo.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/weight_texts.dart';

/// Asks about an unlikely weight; both answers store an entry or go back.
class TypoQuestion extends StatelessWidget {
  /// Creates the question about [weight].
  const TypoQuestion({
    required this.weight,
    required this.typo,
    required this.reference,
    required this.notifier,
    required this.onKeep,
    required this.onUse,
    required this.onChange,
    super.key,
  });

  /// The unlikely weight in kg.
  final double weight;

  /// What was probably meant.
  final WeightTypo typo;

  /// The weight in kg it was compared with, null for the first entry.
  final double? reference;

  /// The settings the weights are written in.
  final TraleNotifier notifier;

  /// Stores the weight as it is; null while something is being stored.
  final VoidCallback? onKeep;

  /// Stores the suggested weight.
  final ValueChanged<double> onUse;

  /// Goes back to the weight.
  final VoidCallback onChange;

  String _short(double weight, {bool showUnit = false}) =>
      notifier.weightText(weight, showUnit: showUnit, trailingZeros: false);

  String _question(AppLocalizations l10n) {
    final String shown = _short(weight, showUnit: true);
    if (typo.suggestion case final double suggestion) {
      return l10n.typoMeant(weight: shown, suggestion: _short(suggestion));
    }
    return switch (reference) {
      final double reference => l10n.typoFar(
        weight: shown,
        reference: _short(reference, showUnit: true),
      ),
      null => l10n.typoFirst(weight: shown),
    };
  }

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
            _question(l10n),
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
                child: Text(l10n.keepWeight(weight: _short(weight))),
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
                      : l10n.useWeight(weight: _short(suggestion)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
