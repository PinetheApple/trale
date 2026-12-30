import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/palette.dart';
import 'package:trale/core/trale_notifier.dart';

/// Trale theme settings page.
///
/// Delegates to [QPThemeSettingsPage], except for the palettes, which include
/// the app's own.
class ThemeSettingsPage extends StatelessWidget {
  /// Constructor.
  const ThemeSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return QPThemeSettingsPage(
      strings: qpStringsFromL10n(context.l10n),
      paletteSection: QPWidgetGroup(
        title: context.l10n.qp_themePalette,
        children: const <Widget>[
          SizedBox(width: double.infinity, child: _PaletteCarousel()),
        ],
      ),
    );
  }
}

class _PaletteCarousel extends StatelessWidget {
  const _PaletteCarousel();

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return QPSelectionCarousel<Palette>(
      items: <Palette>[
        for (final Palette palette in Palette.values)
          if (palette != Palette.system || notifier.systemColorsAvailable)
            palette,
      ],
      isSelected: (Palette palette) => palette == notifier.palette,
      onSelected: (Palette palette) => notifier.palette = palette,
      previewBuilder: (BuildContext context, Palette palette) =>
          _PalettePreview(
            palette: palette,
            colors: notifier
                .themeOf(palette, Theme.of(context).brightness)
                .colorScheme,
            isSelected: palette == notifier.palette,
          ),
    );
  }
}

class _PalettePreview extends StatelessWidget {
  const _PalettePreview({
    required this.palette,
    required this.colors,
    required this.isSelected,
  });

  final Palette palette;
  final ColorScheme colors;
  final bool isSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(QPLayout.smallPadding),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          palette == Palette.standard
              ? context.l10n.defaultPalette
              : palette.name,
          style: Theme.of(context).textTheme.labelMediumEmphasized!.copyWith(
            color: isSelected ? colors.onPrimaryContainer : colors.onSurface,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: QPLayout.smallPadding),
        QPBurgerTheme(colorScheme: colors, isSelected: isSelected),
      ],
    ),
  );
}
