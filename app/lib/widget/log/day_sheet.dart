import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/log/calendar_month.dart';
import 'package:trale/widget/log/change_row.dart';

/// Lets the user choose a day from [firstDay] to [lastDay], or to today, and
/// its time with [showTime].
///
/// [confirmLabel] writes the button that takes a day. Dots mark [entryDays],
/// by default those with a weight, and [needsEntry] leaves only these.
Future<DateTime?> showDaySheet(
  BuildContext context, {
  required String title,
  required String Function(String day) confirmLabel,
  required DateTime selected,
  DateTime? firstDay,
  DateTime? lastDay,
  Iterable<DateTime>? entryDays,
  bool needsEntry = false,
  bool showTime = false,
}) => showAppSheet<DateTime>(
  context: context,
  builder: (_) => _DaySheet(
    title: title,
    confirmLabel: confirmLabel,
    selected: selected,
    firstDay: firstDay,
    lastDay: lastDay,
    entryDays:
        entryDays ??
        MeasurementDatabase().measurements.map((Measurement m) => m.date),
    needsEntry: needsEntry,
    showTime: showTime,
  ),
);

class _DaySheet extends StatefulWidget {
  const _DaySheet({
    required this.title,
    required this.confirmLabel,
    required this.selected,
    required this.firstDay,
    required this.lastDay,
    required this.entryDays,
    required this.needsEntry,
    required this.showTime,
  });

  final String title;
  final String Function(String day) confirmLabel;
  final DateTime selected;
  final DateTime? firstDay;
  final DateTime? lastDay;
  final Iterable<DateTime> entryDays;
  final bool needsEntry;
  final bool showTime;

  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  late final DateTime _firstDay = DateUtils.dateOnly(
    widget.firstDay ?? DateTime(1970),
  );
  late final DateTime _lastDay = DateUtils.dateOnly(widget.lastDay ?? _today);

  late DateTime _selected = widget.selected;
  late DateTime _month = DateTime(_selected.year, _selected.month);
  final DateTime _today = DateTime.now();
  final TextEditingController _typed = TextEditingController();
  bool _isTyping = false;
  String? _error;

  /// The days with an entry, by month.
  final Map<DateTime, Set<int>> _entryDays = <DateTime, Set<int>>{};

  @override
  void initState() {
    super.initState();
    for (final DateTime day in widget.entryDays) {
      _entryDays
          .putIfAbsent(DateTime(day.year, day.month), () => <int>{})
          .add(day.day);
    }
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  DateFormat get _format =>
      Provider.of<TraleNotifier>(context, listen: false).dateFormat(context);

  void _choose(DateTime day) => setState(() {
    _selected = DateTime(
      day.year,
      day.month,
      day.day,
      _selected.hour,
      _selected.minute,
    );
    _month = DateTime(day.year, day.month);
  });

  bool _hasEntry(DateTime day) =>
      _entryDays[DateTime(day.year, day.month)]?.contains(day.day) ?? false;

  bool _canTake(DateTime day) =>
      !day.isBefore(_firstDay) &&
      !day.isAfter(_lastDay) &&
      (!widget.needsEntry || _hasEntry(day));

  /// Why [day] cannot be taken, null if it can.
  String? _errorOf(DateTime? day) {
    final AppLocalizations l10n = context.l10n;
    if (day == null) {
      return l10n.dateNotRead(date: _format.format(_today));
    }
    if (_canTake(day)) {
      return null;
    }
    if (widget.lastDay == null && day.isAfter(_lastDay)) {
      return l10n.dateToCome;
    }
    final DateWords words = DateWords.of(context, listen: false);
    return day.isBefore(_firstDay) || day.isAfter(_lastDay)
        ? l10n.dateOutside(from: words.day(_firstDay), to: words.day(_lastDay))
        : l10n.noEntryThatDay;
  }

  void _onTyped(String text) {
    final DateTime? day = _format.tryParseStrict(text.trim());
    if (_errorOf(day) == null) {
      _choose(day!);
    }
    setState(() => _error = null);
  }

  void _toggleTyping() => setState(() {
    _isTyping = !_isTyping;
    _error = null;
    _typed.clear();
  });

  void _confirm() {
    if (_isTyping && _typed.text.isNotEmpty) {
      final String? error = _errorOf(
        _format.tryParseStrict(_typed.text.trim()),
      );
      if (error != null) {
        setState(() => _error = error);
        return;
      }
    }
    // Keeps the seconds of an entry whose day and time were not changed.
    Navigator.of(context).pop(_selected);
  }

  Future<void> _changeTime() async {
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selected),
    );
    if (time != null && time != TimeOfDay.fromDateTime(_selected) && mounted) {
      setState(
        () => _selected = _selected.copyWith(
          hour: time.hour,
          minute: time.minute,
          second: 0,
          millisecond: 0,
          microsecond: 0,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: widget.title,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_isTyping)
          _field(context)
        else ...<Widget>[
          _monthRow(context),
          CalendarMonth(
            month: _month,
            selected: _selected,
            isEnabled: _canTake,
            hasEntry: _hasEntry,
            onSelected: _choose,
          ),
        ],
        if (widget.showTime)
          ChangeRow(
            icon: PhosphorIconsRegular.clock,
            value: TimeOfDay.fromDateTime(_selected).format(context),
            onTap: _changeTime,
          ),
        _buttons(context),
      ],
    ),
  );

  Widget _monthRow(BuildContext context) {
    final MaterialLocalizations localizations = MaterialLocalizations.of(
      context,
    );
    final DateTime previous = DateTime(_month.year, _month.month - 1);
    final DateTime next = DateTime(_month.year, _month.month + 1);
    Widget arrow(IconData icon, String tooltip, DateTime month, bool isOn) =>
        IconButton(
          onPressed: isOn ? () => setState(() => _month = month) : null,
          tooltip: tooltip,
          color: Theme.of(context).colorScheme.onSurface,
          icon: Icon(icon),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceMd),
      child: Row(
        children: <Widget>[
          arrow(
            PhosphorIconsBold.caretLeft,
            localizations.previousMonthTooltip,
            previous,
            !_month.isBefore(_firstDay) && _month != _firstDay,
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                DateWords.of(context).month(_month),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          arrow(
            PhosphorIconsBold.caretRight,
            localizations.nextMonthTooltip,
            next,
            !next.isAfter(_lastDay),
          ),
        ],
      ),
    );
  }

  Widget _field(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppLayout.spaceLg,
      vertical: AppLayout.spaceSm,
    ),
    child: TextField(
      controller: _typed,
      autofocus: true,
      keyboardType: TextInputType.datetime,
      onChanged: _onTyped,
      onSubmitted: (_) => _confirm(),
      decoration: InputDecoration(
        hintText: context.l10n.dateExample(date: _format.format(_selected)),
        errorText: _error,
      ),
    ),
  );

  Widget _buttons(BuildContext context) {
    final List<Widget> buttons = <Widget>[
      ElevatedButton(
        onPressed: _toggleTyping,
        child: Text(
          _isTyping ? context.l10n.showCalendar : context.l10n.typeDate,
          textAlign: TextAlign.center,
        ),
      ),
      FilledButton(
        onPressed: _isTyping || _canTake(DateUtils.dateOnly(_selected))
            ? _confirm
            : null,
        child: Text(
          widget.confirmLabel(DateWords.of(context).day(_selected)),
          textAlign: TextAlign.center,
        ),
      ),
    ];
    final bool isStacked =
        MediaQuery.textScalerOf(context).scale(1) >= AppLayout.stackedTextScale;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.spaceLg,
        AppLayout.spaceMd,
        AppLayout.spaceLg,
        0,
      ),
      child: isStacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppLayout.spaceSm,
              children: buttons,
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppLayout.spaceSm,
                children: <Widget>[
                  for (final Widget button in buttons) Expanded(child: button),
                ],
              ),
            ),
    );
  }
}
