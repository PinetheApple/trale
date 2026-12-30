import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/body_database.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/body_part_page.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_header.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/body/body_choice.dart';
import 'package:trale/widget/body/body_row.dart';
import 'package:trale/widget/body/log_measurements_button.dart';
import 'package:trale/widget/body/tape_drawing.dart';
import 'package:trale/widget/list_rows.dart';

/// The measurements of the body that are tracked.
class BodyScreen extends StatelessWidget {
  /// Creates the screen.
  const BodyScreen({required this.profileButton, super.key});

  /// Opens the settings.
  final Widget profileButton;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Measurement>>(
    stream: MeasurementDatabase().streamController.stream,
    builder: (BuildContext context, _) {
      final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
      final List<BodyPart> parts = notifier.trackedParts;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppHeader(
            title: context.l10n.navBody,
            actions: <Widget>[
              if (parts.isNotEmpty)
                IconButton(
                  onPressed: () => showBodyChoice(context),
                  tooltip: context.l10n.whatToTrack,
                  color: Theme.of(context).colorScheme.onSurface,
                  icon: const Icon(PhosphorIconsRegular.slidersHorizontal),
                ),
              profileButton,
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: AppLayout.spaceLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: parts.isEmpty
                    ? <Widget>[
                        const TapeDrawing(),
                        BodyChoice(
                          onChosen: (List<BodyPart> parts) =>
                              notifier.trackedParts = parts,
                        ),
                      ]
                    : _list(context, parts),
              ),
            ),
          ),
        ],
      );
    },
  );

  List<Widget> _list(BuildContext context, List<BodyPart> parts) {
    final BodyMeasurement? last = BodyDatabase().records.firstOrNull;
    return <Widget>[
      if (last != null)
        GroupNote(
          context.l10n.lastMeasured(
            day: DateWords.of(context).weekday(last.day),
          ),
        ),
      RowGroup(
        children: <Widget>[
          for (final BodyPart part in parts)
            BodyRow(
              part: part,
              entries: BodyDatabase().of(part),
              onTap: () => openPage(context, BodyPartPage(part: part)),
            ),
        ],
      ),
      const Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppLayout.spaceLg,
          vertical: AppLayout.spaceMd,
        ),
        child: LogMeasurementsButton(),
      ),
    ];
  }
}
