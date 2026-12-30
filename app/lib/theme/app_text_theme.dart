import 'package:material_ui/material_ui.dart';

/// Font of the app, bundled in `assets/fonts/instrument_sans`.
const String appFontFamily = 'InstrumentSans';

/// Fonts for the scripts Instrument Sans does not cover.
const List<String> _fallback = <String>['Roboto', 'Noto Sans'];

/// Weight of the selected entry of the navigation and of the trend's label.
const FontWeight appStrongWeight = FontWeight(650);

/// Digits of equal width, so that numbers line up and do not jump.
const List<FontFeature> _tabular = <FontFeature>[FontFeature.tabularFigures()];

/// [tracking] is the letter spacing relative to [size].
TextStyle _style(
  double size,
  FontWeight weight, {
  required Color color,
  double height = 1.35,
  double tracking = 0,
  List<FontFeature> features = _tabular,
}) => TextStyle(
  inherit: false,
  color: color,
  fontFamily: appFontFamily,
  fontFamilyFallback: _fallback,
  fontSize: size,
  fontWeight: weight,
  height: height,
  letterSpacing: tracking * size,
  leadingDistribution: TextLeadingDistribution.even,
  fontFeatures: features,
  textBaseline: TextBaseline.alphabetic,
  decoration: TextDecoration.none,
);

/// The text styles of the design in [color].
TextTheme appTextTheme(Color color) {
  TextStyle reading(double size, double height, double tracking) => _style(
    size,
    FontWeight.w500,
    color: color,
    height: height,
    tracking: tracking,
    features: const <FontFeature>[],
  );
  return _withEmphasized(
    TextTheme(
      displayLarge: reading(104, 0.98, -0.018),
      displayMedium: reading(72, 1.15, -0.015),
      displaySmall: reading(60, 0.98, -0.018),
      headlineLarge: _style(
        32,
        FontWeight.w600,
        color: color,
        height: 1.15,
        tracking: -0.02,
      ),
      headlineMedium: _style(
        28,
        FontWeight.w500,
        color: color,
        tracking: -0.02,
      ),
      headlineSmall: _style(22, FontWeight.w500, color: color),
      titleLarge: _style(20, FontWeight.w600, color: color),
      titleMedium: _style(16, FontWeight.w600, color: color),
      titleSmall: _style(14, FontWeight.w600, color: color),
      bodyLarge: _style(16, FontWeight.w400, color: color),
      bodyMedium: _style(14, FontWeight.w400, color: color),
      bodySmall: _style(12, FontWeight.w400, color: color),
      labelLarge: _style(16, FontWeight.w600, color: color),
      labelMedium: _style(12, FontWeight.w400, color: color),
      labelSmall: _style(12, FontWeight.w400, color: color),
    ),
  );
}

TextTheme _withEmphasized(TextTheme base) {
  TextStyle strong(TextStyle? style) =>
      style!.copyWith(fontWeight: FontWeight.w600);
  return base.copyWith(
    displayLargeEmphasized: base.displayLarge,
    displayMediumEmphasized: base.displayMedium,
    displaySmallEmphasized: base.displaySmall,
    headlineLargeEmphasized: base.headlineLarge,
    headlineMediumEmphasized: strong(base.headlineMedium),
    headlineSmallEmphasized: strong(base.headlineSmall),
    titleLargeEmphasized: base.titleLarge,
    titleMediumEmphasized: base.titleMedium,
    titleSmallEmphasized: base.titleSmall,
    bodyLargeEmphasized: strong(base.bodyLarge),
    bodyMediumEmphasized: strong(base.bodyMedium),
    bodySmallEmphasized: strong(base.bodySmall),
    labelLargeEmphasized: base.labelLarge,
    labelMediumEmphasized: base.labelMedium!.copyWith(
      fontWeight: appStrongWeight,
    ),
    labelSmallEmphasized: strong(base.labelSmall),
  );
}

/// Styles of the design Material has no name for.
extension AppTextStyles on TextTheme {
  /// The sentence below the main number.
  TextStyle get sentence => bodyLarge!.copyWith(fontSize: 18, height: 1.4);

  /// The title of a list row.
  TextStyle get rowTitle => bodyLarge!.copyWith(fontWeight: FontWeight.w500);

  /// The trend's label on the vertical ruler.
  TextStyle get rulerPointer =>
      titleSmall!.copyWith(fontWeight: appStrongWeight);

  /// The unit beside a number of 104 dp.
  TextStyle get largeUnit => rowTitle.copyWith(fontSize: 24);

  /// The unit beside a number of 72 or 60 dp.
  TextStyle get unit => rowTitle.copyWith(fontSize: 20);

  /// The text of a message at the bottom of the screen.
  TextStyle get message => bodyLarge!.copyWith(fontSize: 15);
}
