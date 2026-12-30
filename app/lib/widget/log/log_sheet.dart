import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/body/body_choice.dart';
import 'package:trale/widget/choice_control.dart';
import 'package:trale/widget/log/measurement_form.dart';
import 'package:trale/widget/log/weight_form.dart';

/// What the log sheet can store.
enum LogSide {
  /// A weight.
  weight,

  /// Measurements of the body.
  measurements,
}

/// Opens the sheet to log a weight, starting at the last one, or measurements
/// of the body, starting with [side].
Future<void> showLogSheet(
  BuildContext context, {
  LogSide side = LogSide.weight,
}) => showAppSheet<void>(
  context: context,
  builder: (_) => LogSheet(
    side: side,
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
  builder: (BuildContext context) => AppSheet(
    title: context.l10n.editEntry,
    child: WeightForm(
      entry: entry,
      weight: entry.measurement.weight,
      date: entry.measurement.date,
      note: entry.measurement.note ?? draftNote,
      focusNote: focusNote,
    ),
  ),
);

/// Opens the sheet to change or delete [records], which are of one day.
Future<void> showEditMeasurements(
  BuildContext context,
  List<BodyMeasurement> records,
) => showAppSheet<void>(
  context: context,
  builder: (BuildContext context) => AppSheet(
    title: context.l10n.editMeasurements,
    child: MeasurementForm(
      parts: <BodyPart>[
        for (final BodyMeasurement record in records) record.part,
      ],
      day: records.first.day,
      edited: records,
    ),
  ),
);

/// The sheet to log a weight or measurements.
class LogSheet extends StatefulWidget {
  /// Creates the sheet starting at [weight] in kg.
  const LogSheet({
    required this.side,
    required this.weight,
    required this.date,
    super.key,
  });

  /// What to log first.
  final LogSide side;

  /// The weight in kg to start at.
  final double weight;

  /// The date and time to start at.
  final DateTime date;

  @override
  State<LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends State<LogSheet> {
  late LogSide _side = widget.side;

  void _show(LogSide side) {
    FocusScope.of(context).unfocus();
    setState(() => _side = side);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppSheet(
      title: l10n.logAction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppLayout.spaceLg,
              vertical: AppLayout.spaceXs,
            ),
            child: SegmentedControl<LogSide>(
              options: LogSide.values,
              selected: _side,
              labelOf: (LogSide side) => switch (side) {
                LogSide.weight => l10n.weight,
                LogSide.measurements => l10n.measurements,
              },
              onSelected: _show,
            ),
          ),
          for (final LogSide side in LogSide.values)
            // Keeps what is filled in on the other side.
            Visibility(
              visible: side == _side,
              maintainState: true,
              child: switch (side) {
                LogSide.weight => WeightForm(
                  weight: widget.weight,
                  date: widget.date,
                ),
                LogSide.measurements => _measurements(context),
              },
            ),
        ],
      ),
    );
  }

  Widget _measurements(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final List<BodyPart> parts = notifier.trackedParts;
    return parts.isEmpty
        ? BodyChoice(
            onChosen: (List<BodyPart> parts) => notifier.trackedParts = parts,
          )
        : MeasurementForm(parts: parts, day: widget.date);
  }
}
