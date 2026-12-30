import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPCapExtension;
import 'package:trale/core/body_database.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/typo.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/body/body_texts.dart';
import 'package:trale/widget/log/body_actions.dart';
import 'package:trale/widget/log/change_row.dart';
import 'package:trale/widget/log/day_sheet.dart';
import 'package:trale/widget/log/edit_buttons.dart';
import 'package:trale/widget/log/entry_actions.dart';
import 'package:trale/widget/log/measurement_field.dart';
import 'package:trale/widget/log/typo_question.dart';

/// The form to log measurements of a day, or to change some.
class MeasurementForm extends StatefulWidget {
  /// Creates the form with a field for each of [parts].
  const MeasurementForm({
    required this.parts,
    required this.day,
    this.edited = const <BodyMeasurement>[],
    super.key,
  });

  /// The measurements to offer.
  final List<BodyPart> parts;

  /// The day to start at.
  final DateTime day;

  /// The measurements to change, empty for new ones.
  final List<BodyMeasurement> edited;

  @override
  State<MeasurementForm> createState() => _MeasurementFormState();
}

class _MeasurementFormState extends State<MeasurementForm> {
  late DateTime _day = widget.day;
  late final Map<BodyPart, TextEditingController> _fields =
      <BodyPart, TextEditingController>{
        for (final BodyPart part in widget.parts)
          part: TextEditingController(text: _startText(part)),
      };

  /// The measurements whose value cannot be right.
  Set<BodyPart> _impossible = const <BodyPart>{};

  /// The unlikely values the user wants to keep.
  final Set<BodyPart> _kept = <BodyPart>{};

  /// The question about a value, null while there is none.
  ({BodyPart part, double value, Typo typo})? _question;
  bool _isSaving = false;

  final GlobalKey _footerKey = GlobalKey();
  late final Map<BodyPart, GlobalKey> _rowKeys = <BodyPart, GlobalKey>{
    for (final BodyPart part in widget.parts) part: GlobalKey(),
  };

  TraleNotifier get _notifier =>
      Provider.of<TraleNotifier>(context, listen: false);

  bool get _isEditing => widget.edited.isNotEmpty;

  /// The measurements that are filled in.
  List<BodyPart> get _filled => <BodyPart>[
    for (final BodyPart part in widget.parts)
      if (_fields[part]!.text.trim().isNotEmpty) part,
  ];

  BodyMeasurement? _editedOf(BodyPart part) => widget.edited
      .where((BodyMeasurement record) => record.part == part)
      .firstOrNull;

  String _startText(BodyPart part) => switch (_editedOf(part)) {
    final BodyMeasurement record =>
      _notifier.bodyUnit(part).format(record.value),
    null => '',
  };

  /// The value of [part], exactly that of the entry until it is changed.
  double? _valueOf(BodyPart part) {
    final String text = _fields[part]!.text;
    return text == _startText(part)
        ? _editedOf(part)?.value
        : _notifier.bodyUnit(part).parse(text);
  }

  /// The entry of [part] closest to the chosen day, other than the edited one.
  BodyMeasurement? _closest(BodyPart part) {
    int distance(BodyMeasurement record) => daysBetween(record.day, _day).abs();
    final Iterable<BodyMeasurement> others = _others(part);
    return others.isEmpty
        ? null
        : others.reduce(
            (BodyMeasurement a, BodyMeasurement b) =>
                distance(b) < distance(a) ? b : a,
          );
  }

  /// All entries of [part] but the edited one, newest first.
  Iterable<BodyMeasurement> _others(BodyPart part) => BodyDatabase()
      .of(part)
      .where((BodyMeasurement record) => record.day != _editedOf(part)?.day);

  @override
  void dispose() {
    for (final TextEditingController field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _changeDay() async {
    FocusScope.of(context).unfocus();
    final DateTime? day = await showDaySheet(
      context,
      title: context.l10n.chooseDay,
      confirmLabel: (String day) => context.l10n.useDay(day: day),
      selected: DateTime(_day.year, _day.month, _day.day),
      entryDays: BodyDatabase().records.map(
        (BodyMeasurement record) => record.day,
      ),
    );
    if (day != null && mounted) {
      setState(() => _day = day);
    }
  }

  void _onChanged(BodyPart part) => setState(() {
    _impossible = <BodyPart>{..._impossible}..remove(part);
    _kept.remove(part);
    _question = null;
  });

  /// Stores what is filled in, or first explains or asks about a value.
  void _save() {
    final Set<BodyPart> impossible = <BodyPart>{
      for (final BodyPart part in _filled)
        if (!part.isPossible(_valueOf(part) ?? 0)) part,
    };
    final ({BodyPart part, double value, Typo typo})? question =
        impossible.isEmpty ? _nextQuestion() : null;
    setState(() {
      _impossible = impossible;
      _question = question;
    });
    if (question != null) {
      FocusScope.of(context).unfocus();
      _scrollTo(_footerKey);
    } else if (impossible.isEmpty) {
      _store();
    } else {
      _scrollTo(_rowKeys[impossible.first]!);
    }
  }

  /// Shows what [key] is at once it is built, as a large text can hide it.
  void _scrollTo(GlobalKey key) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (key.currentContext case final BuildContext context) {
          for (final ScrollPositionAlignmentPolicy policy
              in const <ScrollPositionAlignmentPolicy>[
                ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
                ScrollPositionAlignmentPolicy.keepVisibleAtStart,
              ]) {
            Scrollable.ensureVisible(context, alignmentPolicy: policy);
          }
        }
      });

  ({BodyPart part, double value, Typo typo})? _nextQuestion() {
    for (final BodyPart part in _filled) {
      final double value = _valueOf(part)!;
      final Typo? typo = _kept.contains(part) || value == _editedOf(part)?.value
          ? null
          : findTypo(
              value,
              reference: _closest(part)?.value,
              plausible: part.plausible,
              distance: part.typoDistance,
            );
      if (typo != null) {
        return (part: part, value: value, typo: typo);
      }
    }
    return null;
  }

  Future<void> _store() async {
    final BuildContext lasting = lastingContext(context);
    setState(() => _isSaving = true);
    final bool isSaved = await saveMeasurements(lasting, <BodyMeasurement>[
      for (final BodyPart part in _filled)
        BodyMeasurement(part: part, value: _valueOf(part)!, day: _day),
    ], edited: widget.edited);
    if (mounted) {
      setState(() => _isSaving = false);
      if (isSaved) {
        Navigator.of(context).pop();
      }
    }
  }

  void _delete() {
    final BuildContext lasting = lastingContext(context);
    Navigator.of(context).pop();
    deleteMeasurements(lasting, widget.edited);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      ChangeRow(
        icon: PhosphorIconsRegular.calendarBlank,
        value: daysBetween(_day, DateTime.now()) == 0
            ? context.l10n.navToday
            : DateWords.of(context).weekday(_day),
        onTap: _changeDay,
      ),
      for (final BodyPart part in widget.parts)
        MeasurementField(
          key: _rowKeys[part],
          part: part,
          controller: _fields[part]!,
          hint: _hintOf(part),
          isImpossible: _impossible.contains(part),
          isLast: part == widget.parts.last,
          onChanged: () => _onChanged(part),
        ),
      Padding(
        key: _footerKey,
        padding: const EdgeInsets.fromLTRB(
          AppLayout.spaceLg,
          AppLayout.spaceMd,
          AppLayout.spaceLg,
          0,
        ),
        child: _footer(context),
      ),
    ],
  );

  /// The value [part] has on the chosen day, or the one before.
  String? _hintOf(BodyPart part) {
    final BodyMeasurement? last = _others(part)
        .where((BodyMeasurement record) => daysBetween(record.day, _day) >= 0)
        .firstOrNull;
    if (last == null) {
      return null;
    }
    final String value = _notifier.bodyNumber(part, last.value);
    return daysBetween(last.day, _day) == 0
        ? context.l10n.valueThatDay(value: value)
        : context.l10n.lastValue(value: value);
  }

  Widget _footer(BuildContext context) {
    if (_question case (
      :final BodyPart part,
      :final double value,
      :final Typo typo,
    )) {
      return _questionAbout(context, part, value, typo);
    }
    final List<BodyPart> filled = _filled;
    if (_isEditing) {
      return EditButtons(
        onDelete: _isSaving ? null : _delete,
        onSave: _isSaving || filled.length < widget.parts.length ? null : _save,
      );
    }
    return FilledButton(
      onPressed: _isSaving || filled.isEmpty ? null : _save,
      child: Text(
        filled.isEmpty
            ? context.l10n.save
            : context.l10n.saveMeasurements(count: filled.length),
      ),
    );
  }

  Widget _questionAbout(
    BuildContext context,
    BodyPart part,
    double value,
    Typo typo,
  ) => TypoQuestion(
    value: value,
    shown: _notifier
        .bodyInline(
          context.l10n,
          BodyMeasurement(part: part, value: value, day: _day),
        )
        .inCaps,
    typo: typo,
    reference: switch (_closest(part)) {
      final BodyMeasurement record => _notifier.bodyValue(part, record.value),
      null => null,
    },
    format: (double value) => _notifier.bodyNumber(part, value),
    onKeep: () {
      _kept.add(part);
      _save();
    },
    onUse: (double suggestion) {
      _fields[part]!.text = _notifier.bodyUnit(part).format(suggestion);
      _kept.add(part);
      _save();
    },
    onChange: () => setState(() => _question = null),
  );
}
