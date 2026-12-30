/// Messages after an entry was stored or deleted, each with its way back.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/goal_milestones.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/app_message.dart';
import 'package:trale/widget/log/log_sheet.dart';
import 'package:trale/widget/weight_texts.dart';

/// The context of the navigator, which outlives sheets and rows.
BuildContext lastingContext(BuildContext context) =>
    Navigator.of(context).context;

/// Deletes [entry] and offers to bring it back.
Future<void> deleteEntry(BuildContext context, SortedMeasurement entry) async {
  final BuildContext lasting = lastingContext(context);
  final bool isDeleted = await MeasurementDatabase().deleteMeasurement(entry);
  if (!lasting.mounted) {
    return;
  }
  if (!isDeleted) {
    showFailure(lasting);
    return;
  }
  _showUndoable(
    lasting,
    text: _deletedText(lasting, entry),
    undo: () => MeasurementDatabase().restoreMeasurement(entry),
  );
}

/// Says that [entry] is stored and offers to go back to [previous], or to no
/// entry if it is new.
void showSaved(
  BuildContext context,
  SortedMeasurement entry, {
  SortedMeasurement? previous,
}) => _showUndoable(
  context,
  text: switch (_weightOf(context, entry)) {
    final String weight => context.l10n.savedWeight(weight: weight),
    null => context.l10n.savedEntry,
  },
  undo: () => previous == null
      ? MeasurementDatabase().deleteMeasurement(entry)
      : MeasurementDatabase().restoreMeasurement(previous),
);

/// Says that [entry] was there before and offers to edit it, with the [note]
/// that was typed if it has none.
void showDuplicate(
  BuildContext context,
  SortedMeasurement entry, {
  required String note,
}) => showAppMessage(
  context,
  text: _duplicateText(context, entry),
  actionLabel: context.l10n.editIt,
  onAction: () => showEditSheet(context, entry, draftNote: note),
);

/// Says that nothing was changed.
void showFailure(BuildContext context) =>
    showAppMessage(context, text: context.l10n.actionFailed);

/// Says what just happened to an entry and offers to [undo] it, along with the
/// milestones it reached.
void _showUndoable(
  BuildContext context, {
  required String text,
  required Future<bool> Function() undo,
}) {
  final List<Milestone> reached = MilestoneDatabase().latest;
  showAppMessage(
    context,
    text: text,
    actionLabel: context.l10n.undo,
    onAction: () async {
      if (await undo()) {
        await takeBackMilestones(reached);
      } else if (context.mounted) {
        showFailure(context);
      }
    },
  );
}

String _deletedText(BuildContext context, SortedMeasurement entry) {
  final String day = DateWords.of(
    context,
    listen: false,
  ).day(entry.measurement.date);
  return switch (_weightOf(context, entry)) {
    final String weight => context.l10n.deletedWeight(weight: weight, day: day),
    null => context.l10n.deletedEntry(day: day),
  };
}

String _duplicateText(BuildContext context, SortedMeasurement entry) {
  final String time = TimeOfDay.fromDateTime(
    entry.measurement.date,
  ).format(context);
  return switch (_weightOf(context, entry)) {
    final String weight => context.l10n.alreadyLogged(
      weight: weight,
      time: time,
    ),
    null => context.l10n.alreadyLoggedEntry(time: time),
  };
}

/// The weight of [entry], null where scale readings are hidden.
String? _weightOf(BuildContext context, SortedMeasurement entry) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  return notifier.trendOnly
      ? null
      : notifier.weightText(entry.measurement.weight);
}
