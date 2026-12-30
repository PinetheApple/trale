import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/weight_input.dart';
import 'package:trale/theme/app_layout.dart';

/// The digits to type a weight with.
class WeightKeypad extends StatelessWidget {
  /// Creates the keypad for [input].
  const WeightKeypad({required this.input, required this.onChanged, super.key});

  /// What was typed so far.
  final WeightInput input;

  /// Called with the input after a key.
  final ValueChanged<WeightInput> onChanged;

  static const List<List<String>> _rows = <List<String>>[
    <String>['1', '2', '3'],
    <String>['4', '5', '6'],
    <String>['7', '8', '9'],
  ];

  @override
  Widget build(BuildContext context) => Directionality(
    // Keypads run from left to right in every language.
    textDirection: TextDirection.ltr,
    child: Column(
      spacing: AppLayout.keyGap,
      children: <Widget>[
        for (final List<String> row in _rows)
          _row(<Widget>[for (final String key in row) _digit(context, key)]),
        _row(<Widget>[
          _digit(context, WeightInput.point),
          _digit(context, '0'),
          _key(
            onPressed: () => onChanged(input.erase()),
            child: Icon(
              PhosphorIconsRegular.backspace,
              semanticLabel: context.l10n.deleteDigit,
            ),
          ),
        ]),
      ],
    ),
  );

  Widget _row(List<Widget> keys) => Row(
    spacing: AppLayout.keyGap,
    children: <Widget>[for (final Widget key in keys) Expanded(child: key)],
  );

  Widget _digit(BuildContext context, String digit) => _key(
    onPressed: () => onChanged(input.type(digit)),
    child: Text(digit, style: Theme.of(context).textTheme.headlineSmall),
  );

  Widget _key({required VoidCallback onPressed, required Widget child}) =>
      ElevatedButton(
        onPressed: () {
          HapticFeedback.selectionClick();
          onPressed();
        },
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(
            Size(AppLayout.touchTarget, AppLayout.keyHeight),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppLayout.innerRadius),
            ),
          ),
        ),
        child: child,
      );
}
