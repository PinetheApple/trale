import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/typo.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_input.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/choice_control.dart';
import 'package:trale/widget/first_run/question_layout.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/log/entry_actions.dart';
import 'package:trale/widget/log/typo_question.dart';
import 'package:trale/widget/log/weight_editor.dart';
import 'package:trale/widget/settings/backup_actions.dart';
import 'package:trale/widget/settings/import_flow.dart';
import 'package:trale/widget/weight_texts.dart';

/// Asks for the first weight, or for a backup with older ones.
class WeightQuestion extends StatefulWidget {
  /// Creates the question; [entry] is the answer given before, to change it.
  const WeightQuestion({
    required this.entry,
    required this.onSaved,
    required this.onRestored,
    super.key,
  });

  /// The entry of an earlier answer, null before the first one.
  final SortedMeasurement? entry;

  /// Called with the stored entry.
  final ValueChanged<SortedMeasurement> onSaved;

  /// Called once a file was imported.
  final VoidCallback onRestored;

  @override
  State<WeightQuestion> createState() => _WeightQuestionState();
}

class _WeightQuestionState extends State<WeightQuestion> {
  /// The units in the order of how common they are.
  static const List<TraleUnit> _units = <TraleUnit>[
    TraleUnit.kg,
    TraleUnit.lb,
    TraleUnit.st,
  ];

  /// The weight in kg.
  late double _weight =
      widget.entry?.measurement.weight ?? Preferences().defaultUserWeight;
  WeightInput? _input;
  Typo? _typo;

  /// The last file, if there was nothing to import in it.
  PickedImport? _failed;
  bool _isBusy = false;

  void _save(TraleNotifier notifier) {
    // What the ruler shows, also right after another unit was chosen.
    final double weight = notifier.onGrid(_weight);
    final Typo? typo = findTypo(weight);
    if (typo == null) {
      _store(weight);
    } else {
      setState(() => _typo = typo);
    }
  }

  Future<void> _store(double weight) async {
    setState(() => _isBusy = true);
    final SortedMeasurement? before = widget.entry;
    final Measurement measurement = Measurement(
      weight: weight,
      date: before?.measurement.date ?? DateTime.now(),
    );
    final SaveResult result = before == null
        ? await MeasurementDatabase().insertMeasurement(measurement)
        : await MeasurementDatabase().replaceMeasurement(before, measurement);
    if (!mounted) {
      return;
    }
    setState(() => _isBusy = false);
    if (result.entry case final SortedMeasurement entry) {
      widget.onSaved(entry);
    } else {
      showFailure(context);
    }
  }

  Future<void> _restore() async {
    setState(() => _isBusy = true);
    final bool isDone = await importFromFile(
      context,
      onPicked: (PickedImport picked) =>
          setState(() => _failed = picked.file == null ? picked : null),
    );
    if (!mounted) {
      return;
    }
    setState(() => _isBusy = false);
    if (isDone) {
      widget.onRestored();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return QuestionLayout(
      question: l10n.firstRunWeight,
      hint: l10n.firstRunWeightHint,
      buttons: _buttons(context, notifier),
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppLayout.spaceLg,
            0,
            AppLayout.spaceLg,
            AppLayout.spaceSm,
          ),
          child: SegmentedControl<TraleUnit>(
            options: _units,
            selected: notifier.unit,
            labelOf: (TraleUnit unit) => unit.name,
            onSelected: (TraleUnit unit) => setState(() {
              notifier.unit = unit;
              _input = null;
              _typo = null;
            }),
          ),
        ),
        WeightEditor(
          weight: _weight,
          input: _input,
          semanticLabel: l10n.weight,
          onWeight: (double weight) => setState(() {
            _weight = weight;
            _typo = null;
          }),
          onInput: (WeightInput? input) => setState(() {
            _input = input;
            _typo = null;
          }),
        ),
        GroupNote(l10n.firstRunPrivacy),
        if (_failed case final PickedImport failed) ImportProblemBox(failed),
      ],
    );
  }

  List<Widget> _buttons(BuildContext context, TraleNotifier notifier) {
    if (_typo case final Typo typo) {
      String short(double weight) =>
          notifier.weightText(weight, showUnit: false, trailingZeros: false);
      final double weight = notifier.onGrid(_weight);
      return <Widget>[
        TypoQuestion(
          value: weight,
          shown: notifier.weightText(weight, trailingZeros: false),
          typo: typo,
          reference: null,
          format: short,
          onKeep: _isBusy ? null : () => _store(weight),
          onUse: (double suggestion) => _store(notifier.onGrid(suggestion)),
          onChange: () => setState(() => _typo = null),
        ),
      ];
    }
    final bool canSave = !_isBusy && _weight > 0 && _input?.text != '';
    return <Widget>[
      FilledButton(
        onPressed: canSave ? () => _save(notifier) : null,
        child: Text(context.l10n.saveFirstWeight),
      ),
      if (widget.entry == null)
        ElevatedButton(
          onPressed: _isBusy ? null : _restore,
          child: Text(context.l10n.restoreBackup),
        ),
    ];
  }
}
