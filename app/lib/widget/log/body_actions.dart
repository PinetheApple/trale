/// Changes of body measurements, each with a message and its way back.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/body_database.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/reminder_texts.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/app_message.dart';
import 'package:trale/widget/body/body_texts.dart';
import 'package:trale/widget/log/entry_actions.dart';

/// Stores [records] instead of [edited]; false if the storage reports an
/// error. The [context] has to outlast the sheet.
Future<bool> saveMeasurements(
  BuildContext context,
  List<BodyMeasurement> records, {
  List<BodyMeasurement> edited = const <BodyMeasurement>[],
}) {
  final BodyDatabase database = BodyDatabase();
  final Set<String> known = edited.map(database.keyOf).toSet();
  return _replace(
    context,
    text: context.l10n.savedWeight(weight: _names(context, records)),
    before: <BodyMeasurement>[
      ...edited,
      for (final BodyMeasurement record in records)
        if (!known.contains(database.keyOf(record)))
          ?database.on(record.part, record.day),
    ],
    after: records,
  );
}

/// Deletes [records], which are of one day.
Future<bool> deleteMeasurements(
  BuildContext context,
  List<BodyMeasurement> records,
) => _replace(
  context,
  text: context.l10n.deletedWeight(
    weight: _names(context, records),
    day: DateWords.of(context, listen: false).day(records.first.day),
  ),
  before: records,
  after: const <BodyMeasurement>[],
);

/// A single measurement with its value, or else how many they are.
String _names(BuildContext context, List<BodyMeasurement> records) =>
    records.length == 1
    ? Provider.of<TraleNotifier>(
        context,
        listen: false,
      ).bodyInline(context.l10n, records.single)
    : context.l10n.measurementCount(count: records.length);

Future<bool> _replace(
  BuildContext context, {
  required String text,
  required List<BodyMeasurement> before,
  required List<BodyMeasurement> after,
}) async {
  final bool isDone = await BodyDatabase().replace(
    before: before,
    after: after,
  );
  if (!context.mounted) {
    return isDone;
  }
  if (!isDone) {
    showFailure(context);
    return false;
  }
  final AppLocalizations l10n = context.l10n;
  updateMeasureReminders(l10n);
  showAppMessage(
    context,
    text: text,
    actionLabel: l10n.undo,
    onAction: () async {
      if (await BodyDatabase().replace(before: after, after: before)) {
        await updateMeasureReminders(l10n);
      } else if (context.mounted) {
        showFailure(context);
      }
    },
  );
  return true;
}
