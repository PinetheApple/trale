import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/theme/app_colors.dart';
import 'package:trale/theme/app_component_themes.dart';
import 'package:trale/theme/app_text_theme.dart';

/// The theme of the app for the colour settings in [settings].
///
/// [ownAccent] is set for the app's own palette, see [appColorScheme].
ThemeData appTheme(QPTheme settings, {required bool ownAccent}) {
  final ColorScheme colors = appColorScheme(settings, ownAccent: ownAccent);
  final TextTheme text = appTextTheme(colors.onSurface);
  final bool trueBlack = settings.isDark && settings.isAmoled;
  return ThemeData.from(
    colorScheme: colors,
    textTheme: text,
    useMaterial3: true,
  ).copyWith(
    filledButtonTheme: filledButtonTheme(colors, text),
    elevatedButtonTheme: elevatedButtonTheme(colors, text),
    outlinedButtonTheme: outlinedButtonTheme(colors, text),
    textButtonTheme: textButtonTheme(colors, text),
    iconButtonTheme: iconButtonTheme(colors),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
    ),
    switchTheme: switchTheme(colors),
    checkboxTheme: checkboxTheme(colors),
    radioTheme: radioTheme(colors),
    // ignore: deprecated_member_use
    sliderTheme: const SliderThemeData(year2023: false),
    // ignore: deprecated_member_use
    progressIndicatorTheme: const ProgressIndicatorThemeData(year2023: false),
    inputDecorationTheme: inputDecorationTheme(colors, text),
    snackBarTheme: snackBarTheme(colors, text),
    bottomSheetTheme: bottomSheetTheme(colors),
    dialogTheme: dialogTheme(colors, text),
    popupMenuTheme: popupMenuTheme(colors, text),
    menuTheme: menuTheme(colors),
    dividerTheme: dividerTheme(colors),
    cardTheme: cardTheme(colors),
    listTileTheme: listTileTheme(colors, text),
    navigationBarTheme: navigationBarTheme(colors, text, trueBlack: trueBlack),
    navigationRailTheme: navigationRailTheme(
      colors,
      text,
      trueBlack: trueBlack,
    ),
    appBarTheme: appBarTheme(colors, text),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      },
    ),
  );
}
