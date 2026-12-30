import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_input.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/big_number.dart';
import 'package:trale/widget/log/weight_keypad.dart';
import 'package:trale/widget/ruler/horizontal_ruler.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';
import 'package:trale/widget/ruler/ruler_step_buttons.dart';
import 'package:trale/widget/weight_texts.dart';

/// Sets a weight on a ruler, with buttons for small steps or by typing.
class WeightEditor extends StatefulWidget {
  /// Creates the editor for [weight] in kg.
  const WeightEditor({
    required this.weight,
    required this.input,
    required this.semanticLabel,
    required this.onWeight,
    required this.onInput,
    this.trend,
    this.grid,
    this.unitLabel,
    this.isInvalid = false,
    super.key,
  });

  /// The weight in kg.
  final double weight;

  /// What is typed, null while the ruler shows.
  final WeightInput? input;

  /// What the weight is of, for screen readers.
  final String semanticLabel;

  /// Called with another weight in kg.
  final ValueChanged<double> onWeight;

  /// Called with what is typed, or null when the ruler comes back.
  final ValueChanged<WeightInput?> onInput;

  /// The trend in kg, if the ruler marks it.
  final double? trend;

  /// The values to choose from, by default those of weights.
  final RulerGrid? grid;

  /// The unit behind the number, by default that of the user.
  final String? unitLabel;

  /// Whether the weight cannot be saved.
  final bool isInvalid;

  @override
  State<WeightEditor> createState() => _WeightEditorState();
}

class _WeightEditorState extends State<WeightEditor> {
  /// The weight in kg, which two quick steps change before the next build.
  late double _weight = widget.weight;

  @override
  void didUpdateWidget(WeightEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    _weight = widget.weight;
  }

  void _setWeight(double weight) {
    _weight = weight;
    widget.onWeight(weight);
  }

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final RulerGrid grid = widget.grid ?? notifier.rulerGrid;
    final double scaling = notifier.unit.scaling;
    final String unitLabel = widget.unitLabel ?? notifier.unit.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _number(context, notifier, grid),
        if (widget.input case final WeightInput input)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppLayout.spaceLg,
              vertical: AppLayout.spaceSm,
            ),
            child: WeightKeypad(
              input: input,
              onChanged: (WeightInput input) => _type(notifier, grid, input),
            ),
          )
        else ...<Widget>[
          const SizedBox(height: AppLayout.spaceSm),
          HorizontalRuler(
            value: widget.weight / scaling,
            grid: grid,
            trend: widget.trend == null ? null : widget.trend! / scaling,
            semanticLabel: widget.semanticLabel,
            formatValue: (double value) => '${grid.format(value)} $unitLabel',
            onChanged: (double value) => _setWeight(value * scaling),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppLayout.spaceLg,
              AppLayout.spaceXs,
              AppLayout.spaceLg,
              AppLayout.spaceMd,
            ),
            child: RulerStepButtons(
              value: widget.weight / scaling,
              grid: grid,
              onStep: (int ticks) =>
                  _setWeight(grid.step(_weight / scaling, ticks) * scaling),
            ),
          ),
        ],
      ],
    );
  }

  void _type(TraleNotifier notifier, RulerGrid grid, WeightInput input) {
    widget.onInput(input);
    final double? value = notifier.unit.parseWeight(
      input.text,
      notifier.unitPrecision,
      grid: grid.ticksPerStep,
    );
    if (value != null) {
      _setWeight(value * notifier.unit.scaling);
    }
  }

  void _toggleKeypad(
    BuildContext context,
    TraleNotifier notifier,
    RulerGrid grid,
  ) {
    FocusScope.of(context).unfocus();
    final double scaling = notifier.unit.scaling;
    widget.onInput(
      widget.input != null
          ? null
          : WeightInput.startingAt(
              grid.format(widget.weight / scaling),
              integerDigits: WeightInput.integerDigitsOf(maxWeightKg / scaling),
              decimals: grid.decimals,
            ),
    );
  }

  Widget _number(BuildContext context, TraleNotifier notifier, RulerGrid grid) {
    final WeightInput? input = widget.input;
    final ColorScheme colors = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        onTapHint: input == null
            ? context.l10n.typeWeight
            : context.l10n.useRuler,
        child: InkWell(
          onTap: () => _toggleKeypad(context, notifier, grid),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppLayout.innerRadius,
              children: <Widget>[
                Flexible(
                  child: BigNumber(
                    value:
                        input?.text ??
                        grid.format(widget.weight / notifier.unit.scaling),
                    unit: widget.unitLabel ?? notifier.unit.name,
                    size: BigNumberSize.medium,
                    color: widget.isInvalid ? colors.error : null,
                    showCaret: input != null,
                  ),
                ),
                if (input == null)
                  Icon(
                    PhosphorIconsRegular.pencilSimple,
                    size: AppLayout.iconSize,
                    color: colors.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
