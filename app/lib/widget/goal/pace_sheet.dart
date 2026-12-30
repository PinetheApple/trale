import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_input.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/log/weight_editor.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';
import 'package:trale/widget/weight_texts.dart';

/// Lets the user choose a pace in kg a week, starting at [pace].
Future<double?> showPaceSheet(BuildContext context, {required double pace}) =>
    showAppSheet<double>(
      context: context,
      builder: (_) => _PaceSheet(pace: pace),
    );

class _PaceSheet extends StatefulWidget {
  const _PaceSheet({required this.pace});

  final double pace;

  @override
  State<_PaceSheet> createState() => _PaceSheetState();
}

class _PaceSheetState extends State<_PaceSheet> {
  /// Steps of 0.05, as a pace is much smaller than a weight.
  static const RulerGrid _grid = RulerGrid(20);

  late double _pace = _snapped(widget.pace);
  WeightInput? _input;

  double _snapped(double pace) {
    final double scaling = Provider.of<TraleNotifier>(
      context,
      listen: false,
    ).unit.scaling;
    return _grid.valueOf(max(1, _grid.indexOf(pace / scaling))) * scaling;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final bool canUse =
        _input?.text != '' && _grid.indexOf(_pace / notifier.unit.scaling) > 0;
    return AppSheet(
      title: l10n.pace,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          WeightEditor(
            weight: _pace,
            input: _input,
            grid: _grid,
            unitLabel: l10n.unitPerWeek(unit: notifier.unit.name),
            semanticLabel: l10n.pace,
            onWeight: (double pace) => setState(() => _pace = pace),
            onInput: (WeightInput? input) => setState(() => _input = input),
          ),
          GroupNote(l10n.targetWeightRateAdvice),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppLayout.spaceLg,
              AppLayout.spaceSm,
              AppLayout.spaceLg,
              0,
            ),
            child: FilledButton(
              onPressed: canUse ? () => Navigator.of(context).pop(_pace) : null,
              child: Text(
                l10n.usePace(
                  pace: l10n.pacePerWeek(change: notifier.paceText(_pace)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
