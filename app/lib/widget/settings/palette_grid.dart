import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/palette.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';

/// All palettes to choose from, each with its colour and name.
class PaletteGrid extends StatelessWidget {
  /// Creates the grid.
  const PaletteGrid({super.key});

  /// Palettes beside each other.
  static const int _columns = 4;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final List<Palette> palettes = <Palette>[
      for (final Palette palette in Palette.values)
        if (palette != Palette.system || notifier.systemColorsAvailable)
          palette,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.spaceLg,
        vertical: AppLayout.spaceXs,
      ),
      child: Column(
        spacing: AppLayout.spaceSm,
        children: <Widget>[
          for (int first = 0; first < palettes.length; first += _columns)
            Row(
              spacing: AppLayout.spaceSm,
              children: <Widget>[
                for (int i = first; i < first + _columns; i++)
                  Expanded(
                    child: i < palettes.length
                        ? _choice(context, notifier, palettes[i])
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _choice(
    BuildContext context,
    TraleNotifier notifier,
    Palette palette,
  ) {
    final ThemeData theme = Theme.of(context);
    final bool isSelected = palette == notifier.palette;
    final RoundedRectangleBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppLayout.controlRadius),
      side: isSelected
          ? BorderSide(
              color: theme.colorScheme.primary,
              width: AppLayout.outline,
            )
          : BorderSide.none,
    );
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        type: MaterialType.transparency,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: () => notifier.palette = palette,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppLayout.spaceSm),
            child: Column(
              spacing: AppLayout.rowPadding,
              children: <Widget>[
                _swatch(
                  notifier
                      .themeOf(palette, theme.brightness)
                      .colorScheme
                      .primary,
                ),
                // Shrinks a name that does not fit at a large text size.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _name(context.l10n, palette),
                    style: isSelected
                        ? theme.textTheme.titleSmall
                        : theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _swatch(Color color) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(AppLayout.innerRadius),
    ),
    child: const SizedBox.square(dimension: AppLayout.swatchSize),
  );

  String _name(AppLocalizations l10n, Palette palette) => switch (palette) {
    Palette.standard => l10n.defaultPalette,
    Palette.system => l10n.paletteSystem,
    Palette.water => l10n.paletteWater,
    Palette.berry => l10n.paletteBerry,
    Palette.sand => l10n.paletteSand,
    Palette.fire => l10n.paletteFire,
    Palette.lemon => l10n.paletteLemon,
    Palette.forest => l10n.paletteForest,
    Palette.plum => l10n.palettePlum,
    Palette.teal => l10n.paletteTeal,
    Palette.coffee => l10n.paletteCoffee,
    Palette.amber => l10n.paletteAmber,
  };
}
