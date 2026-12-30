import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart'
    show QPContrast, QPSchemeVariant, QPThemeStateExtension;
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/palette.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/choice_control.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/settings/chart_preview.dart';
import 'package:trale/widget/settings/palette_grid.dart';

/// Name of a [mode].
String themeModeName(AppLocalizations l10n, ThemeMode mode) => switch (mode) {
  ThemeMode.system => l10n.modeSystem,
  ThemeMode.light => l10n.modeLight,
  ThemeMode.dark => l10n.modeDark,
};

/// Settings of the colours, below a chart that shows them.
class AppearanceSettingsPage extends StatelessWidget {
  /// Creates the page.
  const AppearanceSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final bool isPinned = pinsPreview(context);
    return AppPage(
      title: l10n.appearance,
      pinned: isPinned ? const ChartPreview() : null,
      children: <Widget>[
        if (!isPinned) const ChartPreview(),
        GroupTitle(l10n.mode),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
          child: SegmentedControl<ThemeMode>(
            options: ThemeMode.values,
            selected: notifier.themeMode,
            labelOf: (ThemeMode mode) => themeModeName(l10n, mode),
            onSelected: (ThemeMode mode) => notifier.themeMode = mode,
          ),
        ),
        GroupTitle(l10n.colour),
        const PaletteGrid(),
        const SizedBox(height: AppLayout.spaceSm),
        RowGroup(
          children: <Widget>[
            _styleRow(context, notifier),
            SwitchRow(
              title: l10n.trueBlack,
              subtitle: l10n.trueBlackHint,
              value: notifier.isAmoled,
              onChanged: (bool value) => notifier.isAmoled = value,
            ),
            AppListRow(
              title: l10n.contrast,
              value: _contrastName(l10n, notifier.contrastLevel),
              onTap: () => _chooseContrast(context, notifier),
              showChevron: true,
            ),
          ],
        ),
        RowGroup(
          title: l10n.widgets,
          children: <Widget>[
            SwitchRow(
              title: l10n.hideWidgetNumbers,
              subtitle: l10n.hideWidgetNumbersHint,
              value: notifier.hidesWidgetNumbers,
              onChanged: (bool value) => notifier.hidesWidgetNumbers = value,
            ),
          ],
        ),
      ],
    );
  }

  /// The colours of the system palette are fixed, so a style changes nothing.
  Widget _styleRow(BuildContext context, TraleNotifier notifier) {
    final AppLocalizations l10n = context.l10n;
    final bool isFixed = notifier.palette == Palette.system;
    return AppListRow(
      title: l10n.colourStyle,
      subtitle: isFixed ? l10n.colourStyleSystem : l10n.colourStyleHint,
      value: isFixed ? null : _styleName(l10n, notifier.schemeVariant),
      enabled: !isFixed,
      onTap: () => _chooseStyle(context, notifier),
      showChevron: true,
    );
  }

  Future<void> _chooseStyle(
    BuildContext context,
    TraleNotifier notifier,
  ) async {
    final QPSchemeVariant? style = await showChoiceSheet<QPSchemeVariant>(
      context,
      title: context.l10n.colourStyle,
      options: const <QPSchemeVariant>[
        QPSchemeVariant.material,
        QPSchemeVariant.neutral,
        QPSchemeVariant.vibrant,
        QPSchemeVariant.expressive,
        QPSchemeVariant.monochrome,
        QPSchemeVariant.material2,
        QPSchemeVariant.seed,
      ],
      selected: notifier.schemeVariant,
      labelOf: (QPSchemeVariant style) => _styleName(context.l10n, style),
    );
    if (style != null) {
      notifier.schemeVariant = style;
    }
  }

  String _styleName(AppLocalizations l10n, QPSchemeVariant style) =>
      switch (style) {
        QPSchemeVariant.material => l10n.styleBalanced,
        QPSchemeVariant.neutral => l10n.styleNeutral,
        QPSchemeVariant.vibrant => l10n.styleVibrant,
        QPSchemeVariant.expressive => l10n.styleExpressive,
        QPSchemeVariant.monochrome => l10n.styleMonochrome,
        QPSchemeVariant.material2 => l10n.styleFaithful,
        QPSchemeVariant.seed => l10n.styleContent,
      };

  Future<void> _chooseContrast(
    BuildContext context,
    TraleNotifier notifier,
  ) async {
    final QPContrast? contrast = await showChoiceSheet<QPContrast>(
      context,
      title: context.l10n.contrast,
      options: QPContrast.values,
      selected: notifier.contrastLevel,
      labelOf: (QPContrast contrast) => _contrastName(context.l10n, contrast),
    );
    if (contrast != null) {
      notifier.contrastLevel = contrast;
    }
  }

  String _contrastName(AppLocalizations l10n, QPContrast contrast) =>
      contrast == QPContrast.normal
      ? l10n.contrastStandard
      : l10n.contrastLevel(level: contrast.index);
}
