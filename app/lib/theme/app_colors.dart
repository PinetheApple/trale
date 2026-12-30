import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';

/// Seed of the app's own palette, and its accent in light mode.
const Color appSeedColor = Color(0xFF0C5868);

/// Barrier behind sheets and dialogs.
const Color appScrim = Color(0x8C080E10);

/// Neutral colours of one brightness.
class _Neutrals {
  const _Neutrals({
    required this.background,
    required this.raised,
    required this.fill,
    required this.text,
    required this.secondaryText,
    required this.hairline,
    required this.tick,
    required this.error,
    required this.onError,
    required this.errorTint,
    required this.onErrorTint,
  });

  static const _Neutrals light = _Neutrals(
    background: Color(0xFFF5F7F7),
    raised: Color(0xFFFFFFFF),
    fill: Color(0xFFE7ECEC),
    text: Color(0xFF141D20),
    secondaryText: Color(0xFF526064),
    hairline: Color(0xFFD9E0E1),
    tick: Color(0xFF7A888C),
    error: Color(0xFFA5342A),
    onError: Color(0xFFFFFFFF),
    errorTint: Color(0xFFFBE3DF),
    onErrorTint: Color(0xFF6B1C15),
  );

  static const _Neutrals dark = _Neutrals(
    background: Color(0xFF0F1416),
    raised: Color(0xFF192124),
    fill: Color(0xFF253034),
    text: Color(0xFFE5ECEE),
    secondaryText: Color(0xFFA0AEB2),
    hairline: Color(0xFF2A3539),
    tick: Color(0xFF73858B),
    error: Color(0xFFFFB4A9),
    onError: Color(0xFF5A1F19),
    errorTint: Color(0xFF5A1F19),
    onErrorTint: Color(0xFFFFDAD4),
  );

  final Color background;
  final Color raised;
  final Color fill;
  final Color text;
  final Color secondaryText;
  final Color hairline;
  final Color tick;
  final Color error;
  final Color onError;
  final Color errorTint;
  final Color onErrorTint;
}

/// Accent colours of the app's own palette in one brightness.
class _Accent {
  const _Accent({
    required this.color,
    required this.onColor,
    required this.tint,
    required this.onTint,
  });

  static const _Accent light = _Accent(
    color: appSeedColor,
    onColor: Color(0xFFFFFFFF),
    tint: Color(0xFFD3E8ED),
    onTint: Color(0xFF07323C),
  );

  static const _Accent dark = _Accent(
    color: Color(0xFF7FCADB),
    onColor: Color(0xFF04313B),
    tint: Color(0xFF14414C),
    onTint: Color(0xFFCDEAF1),
  );

  final Color color;
  final Color onColor;
  final Color tint;
  final Color onTint;
}

/// The colours of the design for the settings in [settings].
///
/// The accent comes from the palette, everything else is the same in all of
/// them. [ownAccent] uses the colours drawn for the app's own palette, which
/// exist for the default contrast and scheme variant only.
///
/// Widgets use `surface` for the page, `surfaceContainerLow` for what is
/// raised above it and `surfaceContainerHighest` for the fill of controls. The
/// roles in between suit the cards and dialogs of quantumphysique.
ColorScheme appColorScheme(QPTheme settings, {required bool ownAccent}) {
  final ColorScheme generated = settings.themeData.colorScheme;
  final bool drawn =
      ownAccent &&
      settings.contrast == 0 &&
      settings.schemeVariant == DynamicSchemeVariant.tonalSpot;
  final ColorScheme accented = drawn
      ? _withAccent(generated, settings.isDark ? _Accent.dark : _Accent.light)
      : generated;
  return _withNeutrals(
    accented,
    settings.isDark ? _Neutrals.dark : _Neutrals.light,
    contrast: settings.contrast,
    trueBlack: settings.isDark && settings.isAmoled,
  );
}

ColorScheme _withAccent(ColorScheme scheme, _Accent accent) => scheme.copyWith(
  primary: accent.color,
  onPrimary: accent.onColor,
  primaryContainer: accent.tint,
  onPrimaryContainer: accent.onTint,
  surfaceTint: accent.color,
);

ColorScheme _withNeutrals(
  ColorScheme scheme,
  _Neutrals neutrals, {
  required double contrast,
  required bool trueBlack,
}) {
  Color towardsText(Color color) => Color.lerp(color, neutrals.text, contrast)!;
  final bool light = scheme.brightness == Brightness.light;
  final Color background = trueBlack ? Colors.black : neutrals.background;
  return scheme.copyWith(
    // One accent: Material's secondary colour marks selections and repeats it.
    secondary: scheme.primary,
    onSecondary: scheme.onPrimary,
    secondaryContainer: scheme.primaryContainer,
    onSecondaryContainer: scheme.onPrimaryContainer,
    surface: background,
    onSurface: neutrals.text,
    onSurfaceVariant: towardsText(neutrals.secondaryText),
    surfaceDim: light ? neutrals.fill : background,
    surfaceBright: light ? neutrals.raised : neutrals.fill,
    surfaceContainerLowest: neutrals.raised,
    surfaceContainerLow: neutrals.raised,
    surfaceContainer: light ? neutrals.fill : neutrals.raised,
    surfaceContainerHigh: neutrals.background,
    surfaceContainerHighest: neutrals.fill,
    outline: towardsText(neutrals.tick),
    outlineVariant: towardsText(neutrals.hairline),
    error: neutrals.error,
    onError: neutrals.onError,
    errorContainer: neutrals.errorTint,
    onErrorContainer: neutrals.onErrorTint,
    inverseSurface: neutrals.text,
    onInverseSurface: neutrals.background,
  );
}
