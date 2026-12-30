import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPCapExtension;
import 'package:trale/core/date_words.dart';
import 'package:trale/core/interpolation.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/settings_chart_details.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/choice_control.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/settings/chart_preview.dart';

/// Name of the smoothing in use.
String smoothingName(AppLocalizations l10n, TraleNotifier notifier) =>
    notifier.physiologicalModel && notifier.autoStrength
    ? l10n.smoothingAutomatic
    : _strengthName(l10n, notifier.interpolStrength);

String _strengthName(AppLocalizations l10n, InterpolStrength strength) =>
    switch (strength) {
      InterpolStrength.none => l10n.none.inCaps,
      InterpolStrength.soft => l10n.soft.inCaps,
      InterpolStrength.medium => l10n.smoothingMedium,
      InterpolStrength.strong => l10n.strong.inCaps,
    };

/// Settings of the trend, below a chart that shows them.
class TrendSettingsPage extends StatelessWidget {
  /// Creates the page.
  const TrendSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final bool isPinned = pinsPreview(context);
    final bool isAutomatic =
        notifier.physiologicalModel && notifier.autoStrength;
    return AppPage(
      title: l10n.trendAndChart,
      pinned: isPinned ? const ChartPreview() : null,
      children: <Widget>[
        if (!isPinned) const ChartPreview(),
        GroupTitle(l10n.smoothing),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
          child: SegmentedControl<InterpolStrength>(
            options: InterpolStrength.values,
            selected: notifier.interpolStrength,
            labelOf: (InterpolStrength strength) =>
                _strengthName(l10n, strength),
            onSelected: isAutomatic
                ? null
                : (InterpolStrength strength) =>
                      notifier.interpolStrength = strength,
          ),
        ),
        GroupNote(l10n.smoothingHint),
        RowGroup(
          children: <Widget>[
            SwitchRow(
              title: l10n.learnFromData,
              subtitle: l10n.learnFromDataHint,
              value: notifier.physiologicalModel,
              onChanged: (bool value) => notifier.physiologicalModel = value,
            ),
            _automaticRow(isAutomatic: isAutomatic),
            SwitchRow(
              title: l10n.trendOnly,
              subtitle: l10n.trendOnlyHint,
              value: notifier.trendOnly,
              onChanged: (bool value) => notifier.trendOnly = value,
            ),
            _statisticsRow(context, notifier),
            AppListRow(
              title: l10n.chartDetails,
              subtitle: l10n.chartDetailsHint,
              value: chartStyleName(l10n, notifier),
              onTap: () => openPage(context, const ChartDetailsPage()),
              showChevron: true,
            ),
          ],
        ),
      ],
    );
  }

  /// The phase is known once the curve is computed, which the stream says.
  Widget _automaticRow({required bool isAutomatic}) =>
      StreamBuilder<List<Measurement>>(
        stream: MeasurementDatabase().streamController.stream,
        builder: (BuildContext context, _) {
          final AppLocalizations l10n = context.l10n;
          final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
          return SwitchRow(
            title: l10n.automaticStrength,
            subtitle: !notifier.physiologicalModel
                ? l10n.needsSetting(setting: l10n.learnFromData)
                : (isAutomatic ? _phase(context) : null) ??
                      l10n.autoStrengthSubtitle,
            value: isAutomatic,
            onChanged: notifier.physiologicalModel
                ? (bool value) => notifier.autoStrength = value
                : null,
          );
        },
      );

  /// Whether the trend holds or follows a change, and since when.
  String? _phase(BuildContext context) {
    final ChangePhase? phase = MeasurementInterpolation().changePhase;
    if (phase == null) {
      return null;
    }
    final String since = DateWords.of(context).day(phase.since);
    return phase.following
        ? context.l10n.autoStrengthFollowing(date: since)
        : context.l10n.autoStrengthCalm(date: since);
  }

  Widget _statisticsRow(BuildContext context, TraleNotifier notifier) {
    final AppLocalizations l10n = context.l10n;
    return AppListRow(
      title: l10n.statisticsUse,
      subtitle: notifier.trendOnly ? l10n.statisticsTrendOnly : null,
      value: _statisticsName(l10n, usesTrend: notifier.statsShowTrend),
      enabled: !notifier.trendOnly,
      onTap: () => _chooseStatistics(context, notifier),
      showChevron: true,
    );
  }

  Future<void> _chooseStatistics(
    BuildContext context,
    TraleNotifier notifier,
  ) async {
    final bool? usesTrend = await showChoiceSheet<bool>(
      context,
      title: context.l10n.statisticsUse,
      options: const <bool>[true, false],
      selected: notifier.statsUseInterpolation,
      labelOf: (bool usesTrend) =>
          _statisticsName(context.l10n, usesTrend: usesTrend),
    );
    if (usesTrend != null) {
      notifier.statsUseInterpolation = usesTrend;
    }
  }

  String _statisticsName(AppLocalizations l10n, {required bool usesTrend}) =>
      usesTrend ? l10n.statisticsTrend : l10n.statisticsScale;
}
