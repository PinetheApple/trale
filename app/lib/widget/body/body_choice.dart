import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/body/body_texts.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';

/// Lets the user change which measurements are tracked.
Future<void> showBodyChoice(BuildContext context) => showAppSheet<void>(
  context: context,
  builder: (BuildContext context) => AppSheet(
    title: context.l10n.whatToTrack,
    child: BodyChoice(
      hasIntro: false,
      onChosen: (List<BodyPart> parts) {
        Provider.of<TraleNotifier>(context, listen: false).trackedParts = parts;
        Navigator.of(context).pop();
      },
    ),
  ),
);

/// Chooses which measurements to track.
class BodyChoice extends StatefulWidget {
  /// Creates the choice, which starts with those in use.
  const BodyChoice({required this.onChosen, this.hasIntro = true, super.key});

  /// Called with the chosen measurements, at least one.
  final ValueChanged<List<BodyPart>> onChosen;

  /// Whether a sentence says why to measure.
  final bool hasIntro;

  @override
  State<BodyChoice> createState() => _BodyChoiceState();
}

class _BodyChoiceState extends State<BodyChoice> {
  /// What the first choice suggests.
  static const List<BodyPart> _suggested = <BodyPart>[
    BodyPart.waist,
    BodyPart.hips,
  ];

  late final Set<BodyPart> _chosen = _start().toSet();

  List<BodyPart> _start() {
    final List<BodyPart> tracked = Provider.of<TraleNotifier>(
      context,
      listen: false,
    ).trackedParts;
    return tracked.isEmpty ? _suggested : tracked;
  }

  void _toggle(BodyPart part) => setState(
    () => _chosen.contains(part) ? _chosen.remove(part) : _chosen.add(part),
  );

  void _confirm() => widget.onChosen(<BodyPart>[
    for (final BodyPart part in BodyPart.values)
      if (_chosen.contains(part)) part,
  ]);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.hasIntro)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppLayout.spaceLg,
              vertical: AppLayout.spaceSm,
            ),
            child: Text(
              l10n.bodyIntro,
              style: Theme.of(context).textTheme.sentence,
            ),
          ),
        RowGroup(
          children: <Widget>[
            for (final BodyPart part in BodyPart.values)
              CheckRow(
                title: part.title(l10n),
                value: _chosen.contains(part),
                onChanged: () => _toggle(part),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppLayout.spaceLg,
            AppLayout.spaceMd,
            AppLayout.spaceLg,
            0,
          ),
          child: FilledButton(
            onPressed: _chosen.isEmpty ? null : _confirm,
            child: Text(
              _chosen.isEmpty
                  ? l10n.chooseOne
                  : l10n.trackThese(number: 'n${_chosen.length}'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}
