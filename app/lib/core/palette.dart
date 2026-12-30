import 'package:quantumphysique/quantumphysique.dart';

/// Colour palettes to choose from: the app's own and the ones of
/// quantumphysique, whose names are stored in released versions and backups.
enum Palette {
  /// The app's own accent.
  standard(null),

  /// The colours of the Android system.
  system(QPCustomTheme.system),

  /// Blue.
  water(QPCustomTheme.water),

  /// Deep pink.
  berry(QPCustomTheme.berry),

  /// Warm brown.
  sand(QPCustomTheme.sand),

  /// Red.
  fire(QPCustomTheme.fire),

  /// Citrus yellow.
  lemon(QPCustomTheme.lemon),

  /// Green.
  forest(QPCustomTheme.forest),

  /// Purple.
  plum(QPCustomTheme.plum),

  /// Teal.
  teal(QPCustomTheme.teal),

  /// Coffee brown.
  coffee(QPCustomTheme.coffee),

  /// Bright amber.
  amber(QPCustomTheme.amber);

  const Palette(this.qpTheme);

  /// The palette of quantumphysique behind this one, null for the app's own.
  final QPCustomTheme? qpTheme;
}

/// Reads a stored [Palette].
extension PaletteParsing on String {
  /// The palette of this name, or null if there is none.
  Palette? toPalette() => Palette.values.asNameMap()[this];
}
