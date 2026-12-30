import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/choice_control.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/settings/chart_preview.dart';

/// Name of the style the charts have now.
String chartStyleName(AppLocalizations l10n, TraleNotifier notifier) =>
    _styleName(l10n, isScientific: notifier.showsBand);

String _styleName(AppLocalizations l10n, {required bool isScientific}) =>
    isScientific ? l10n.chartScientific : l10n.chartSimple;

/// Settings of the look of the charts, below one that shows them.
class ChartDetailsPage extends StatelessWidget {
  /// Creates the page.
  const ChartDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final bool isPinned = pinsPreview(context);
    final String? reason = _reasonAgainstBand(l10n, notifier);
    final bool canAnimate = !notifier.trendOnly;
    return AppPage(
      title: l10n.chartDetails,
      pinned: isPinned ? const ChartPreview() : null,
      children: <Widget>[
        if (!isPinned) const ChartPreview(),
        GroupTitle(l10n.chartStyle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
          child: SegmentedControl<bool>(
            options: const <bool>[false, true],
            selected: notifier.showsBand,
            labelOf: (bool isScientific) =>
                _styleName(l10n, isScientific: isScientific),
            onSelected: reason == null
                ? (bool isScientific) => notifier.scientificChart = isScientific
                : null,
          ),
        ),
        GroupNote(<String>[l10n.chartScientificHint, ?reason].join(' ')),
        RowGroup(
          children: <Widget>[
            SwitchRow(
              title: l10n.guideStripes,
              subtitle: l10n.guideStripesHint,
              value: notifier.chartStripes,
              onChanged: (bool value) => notifier.chartStripes = value,
            ),
            SwitchRow(
              title: l10n.animatedReadings,
              subtitle: canAnimate
                  ? null
                  : l10n.hiddenByTrendOnly(setting: l10n.trendOnly),
              value: notifier.animatedMeasurements,
              onChanged: canAnimate
                  ? (bool value) => notifier.animatedMeasurements = value
                  : null,
            ),
            SwitchRow(
              title: l10n.readingShapes,
              subtitle: notifier.animatedMeasurements
                  ? null
                  : l10n.needsSetting(setting: l10n.animatedReadings),
              value: notifier.animatedMeasurements && notifier.expressiveShapes,
              onChanged: canAnimate && notifier.animatedMeasurements
                  ? (bool value) => notifier.expressiveShapes = value
                  : null,
            ),
          ],
        ),
      ],
    );
  }

  /// Why the band cannot show, null if it can.
  String? _reasonAgainstBand(AppLocalizations l10n, TraleNotifier notifier) =>
      notifier.trendOnly
      ? l10n.scientificNeedsReadings(setting: l10n.trendOnly)
      : notifier.scientificChartAvailable
      ? null
      : notifier.physiologicalModel
      ? l10n.scientificNeedsSmoothing
      : '${l10n.needsSetting(setting: l10n.learnFromData)}.';
}
