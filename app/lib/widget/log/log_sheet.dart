import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_input.dart';
import 'package:trale/core/weight_typo.dart';
import 'package:trale/theme/app_component_themes.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/log/change_row.dart';
import 'package:trale/widget/log/day_sheet.dart';
import 'package:trale/widget/log/entry_actions.dart';
import 'package:trale/widget/log/note_field.dart';
import 'package:trale/widget/log/typo_question.dart';
import 'package:trale/widget/log/weight_editor.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';
import 'package:trale/widget/weight_texts.dart';

/// Opens the sheet to log a weight, starting at the last one.
Future<void> showLogSheet(BuildContext context) => showAppSheet<void>(
  context: context,
  builder: (_) => LogSheet(
    weight: _startWeight(
      isTrendOnly: Provider.of<TraleNotifier>(context, listen: false).trendOnly,
    ),
    date: DateTime.now(),
  ),
);

/// The last weight in kg, or the trend on its day where readings are hidden.
double _startWeight({required bool isTrendOnly}) {
  final Measurement? last =
      MeasurementDatabase().sortedMeasurements.firstOrNull?.measurement;
  if (last == null) {
    return Preferences().defaultUserWeight;
  }
  return isTrendOnly
      ? MeasurementInterpolation().interpolationForDay(last.date)!
      : last.weight;
}

/// Opens the sheet to change or delete [entry].
///
/// [draftNote] is filled in if the entry has no note, and [focusNote] starts
/// with typing one.
Future<void> showEditSheet(
  BuildContext context,
  SortedMeasurement entry, {
  String draftNote = '',
  bool focusNote = false,
}) => showAppSheet<void>(
  context: context,
  builder: (_) => LogSheet(
    entry: entry,
    weight: entry.measurement.weight,
    date: entry.measurement.date,
    note: entry.measurement.note ?? draftNote,
    focusNote: focusNote,
  ),
);

/// The sheet to log a weight, or to change an entry.
class LogSheet extends StatefulWidget {
  /// Creates the sheet starting at [weight] in kg.
  const LogSheet({
    required this.weight,
    required this.date,
    this.entry,
    this.note = '',
    this.focusNote = false,
    super.key,
  });

  /// The entry to change, null for a new one.
  final SortedMeasurement? entry;

  /// The weight in kg to start at.
  final double weight;

  /// The date and time to start at.
  final DateTime date;

  /// The note to start with.
  final String note;

  /// Whether to start with typing the note.
  final bool focusNote;

  @override
  State<LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends State<LogSheet> {
  /// The weight in kg, exactly that of the entry until it is changed.
  late double _weight = widget.weight;
  late DateTime _date = widget.date;
  late final TextEditingController _note = TextEditingController(
    text: widget.note,
  );

  /// What is typed on the keypad, null while the ruler shows.
  WeightInput? _input;

  /// The question about the weight, null while there is none.
  WeightTypo? _typo;
  bool _isSaving = false;

  TraleNotifier get _notifier =>
      Provider.of<TraleNotifier>(context, listen: false);

  RulerGrid get _grid => _notifier.rulerGrid;

  double get _scaling => _notifier.unit.scaling;

  /// The entry closest in time to the chosen date, other than the edited one.
  double? get _reference {
    Duration distance(SortedMeasurement entry) =>
        entry.measurement.date.difference(_date).abs();
    SortedMeasurement? closest;
    for (final SortedMeasurement entry
        in MeasurementDatabase().sortedMeasurements) {
      if (entry.key != widget.entry?.key &&
          (closest == null || distance(entry) < distance(closest))) {
        closest = entry;
      }
    }
    return closest?.measurement.weight;
  }

  /// The trend in kg on the chosen day, if there is one.
  double? get _trend {
    final List<SortedMeasurement> entries =
        MeasurementDatabase().sortedMeasurements;
    if (daysWithEntries(entries) < trendFirstDays) {
      return null;
    }
    return MeasurementInterpolation().interpolationForDay(_date);
  }

  bool get _canSave => !_isSaving && _weight > 0 && _input?.text != '';

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _changeDate() async {
    FocusScope.of(context).unfocus();
    final DateTime? date = await showDaySheet(
      context,
      title: context.l10n.chooseDay,
      confirmLabel: (String day) => context.l10n.useDay(day: day),
      selected: _date,
      showTime: true,
    );
    if (date != null && mounted) {
      setState(() => _date = date);
    }
  }

  /// Stores the entry, or asks first if the weight looks mistyped.
  void _save() {
    final WeightTypo? typo = _weight == widget.entry?.measurement.weight
        ? null
        : findWeightTypo(_weight, reference: _reference);
    if (typo == null) {
      _store(_weight);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _typo = typo);
  }

  void _useSuggestion(double suggestion) =>
      _store(_grid.valueOf(_grid.indexOf(suggestion / _scaling)) * _scaling);

  Future<void> _store(double weight) async {
    final SortedMeasurement? entry = widget.entry;
    final Measurement measurement = Measurement(
      weight: weight,
      date: _date,
      note: _note.text,
    );
    final BuildContext lasting = lastingContext(context);
    setState(() => _isSaving = true);
    final SaveResult result = entry == null
        ? await MeasurementDatabase().insertMeasurement(measurement)
        : await MeasurementDatabase().replaceMeasurement(entry, measurement);
    if (mounted) {
      setState(() => _isSaving = false);
      if (result.status != SaveStatus.failed) {
        Navigator.of(context).pop();
      }
    }
    if (!lasting.mounted) {
      return;
    }
    switch (result.status) {
      case SaveStatus.saved:
        showSaved(lasting, result.entry!, previous: entry);
      case SaveStatus.duplicate:
        showDuplicate(lasting, result.entry!, note: _note.text);
      case SaveStatus.failed:
        showFailure(lasting);
    }
  }

  void _delete() {
    final BuildContext lasting = lastingContext(context);
    Navigator.of(context).pop();
    deleteEntry(lasting, widget.entry!);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppSheet(
      title: widget.entry == null ? l10n.logAction : l10n.editEntry,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ChangeRow(
            icon: PhosphorIconsRegular.calendarBlank,
            value: _dateText(context),
            onTap: _changeDate,
          ),
          WeightEditor(
            weight: _weight,
            input: _input,
            trend: _trend,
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
          if (_input == null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppLayout.spaceLg,
              ),
              child: NoteField(controller: _note, autofocus: widget.focusNote),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppLayout.spaceLg,
              AppLayout.spaceMd,
              AppLayout.spaceLg,
              0,
            ),
            child: _footer(context),
          ),
        ],
      ),
    );
  }

  String _dateText(BuildContext context) {
    final String time = TimeOfDay.fromDateTime(_date).format(context);
    return _date.sameDay(DateTime.now())
        ? context.l10n.todayAtTime(time: time)
        : context.l10n.dayAtTime(
            day: DateWords.of(context).weekday(_date),
            time: time,
          );
  }

  Widget _footer(BuildContext context) {
    if (_typo case final WeightTypo typo) {
      return TypoQuestion(
        weight: _weight,
        typo: typo,
        reference: _notifier.trendOnly ? null : _reference,
        notifier: _notifier,
        onKeep: _isSaving ? null : () => _store(_weight),
        onUse: _useSuggestion,
        onChange: () => setState(() => _typo = null),
      );
    }
    final VoidCallback? onSave = _canSave ? _save : null;
    if (widget.entry == null) {
      return FilledButton(
        onPressed: onSave,
        child: Text(
          context.l10n.saveWeight(
            weight: _notifier.weightText(
              _weight,
              trailingZeros: _input == null,
            ),
          ),
        ),
      );
    }
    return Row(
      spacing: AppLayout.spaceSm,
      children: <Widget>[
        Expanded(
          child: FilledButton.icon(
            onPressed: _isSaving ? null : _delete,
            style: dangerButtonStyle(context),
            icon: const Icon(PhosphorIconsBold.trash),
            label: Text(context.l10n.delete),
          ),
        ),
        Expanded(
          child: FilledButton(
            onPressed: onSave,
            child: Text(context.l10n.save),
          ),
        ),
      ],
    );
  }
}
