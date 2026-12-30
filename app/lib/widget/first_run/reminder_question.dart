import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart'
    show QPReminderStateExtension;
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/first_run/question_layout.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/settings/allow_notifications.dart';
import 'package:trale/widget/settings/day_boxes.dart';

/// Asks when to remind, and only then for the permission to.
class ReminderQuestion extends StatefulWidget {
  /// Creates the question.
  const ReminderQuestion({required this.onAnswered, super.key});

  /// Called once the reminder is on, or none is wanted.
  final VoidCallback onAnswered;

  @override
  State<ReminderQuestion> createState() => _ReminderQuestionState();
}

class _ReminderQuestionState extends State<ReminderQuestion> {
  List<int> _days = const <int>[
    DateTime.monday,
    DateTime.wednesday,
    DateTime.friday,
  ];
  TimeOfDay _time = const TimeOfDay(hour: 7, minute: 0);

  Future<void> _chooseTime() async {
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (time != null && mounted) {
      setState(() => _time = time);
    }
  }

  Future<void> _turnOn() async {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    if (!await allowNotifications(context) || !mounted) {
      return;
    }
    notifier
      ..reminderDays = _days
      ..reminderTime = _time
      ..reminderEnabled = true;
    widget.onAnswered();
    await armReminders(l10n);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return QuestionLayout(
      question: l10n.firstRunReminder,
      hint: l10n.firstRunReminderHint,
      buttons: <Widget>[
        FilledButton(
          onPressed: _days.isEmpty ? null : _turnOn,
          child: Text(l10n.remindMe),
        ),
        ElevatedButton(
          onPressed: widget.onAnswered,
          child: Text(l10n.noReminders),
        ),
      ],
      children: <Widget>[
        DayBoxes(
          selected: _days,
          onChanged: (List<int> days) => setState(() => _days = days),
        ),
        AppListRow(
          title: l10n.time,
          value: _time.format(context),
          onTap: _chooseTime,
          showChevron: true,
        ),
      ],
    );
  }
}
