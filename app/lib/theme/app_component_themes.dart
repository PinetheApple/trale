/// Looks of the Material widgets, so that screens use them as they are.
library;

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/theme/app_colors.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';

final RoundedRectangleBorder _controlShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(AppLayout.controlRadius),
);

ButtonStyle _buttonStyle(TextTheme text) => ButtonStyle(
  minimumSize: const WidgetStatePropertyAll<Size>(
    Size(AppLayout.touchTarget, AppLayout.buttonHeight),
  ),
  padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
    EdgeInsets.symmetric(
      horizontal: AppLayout.spaceMd,
      vertical: AppLayout.spaceSm,
    ),
  ),
  shape: WidgetStatePropertyAll<OutlinedBorder>(_controlShape),
  textStyle: WidgetStatePropertyAll<TextStyle>(text.labelLarge!),
  iconSize: const WidgetStatePropertyAll<double>(AppLayout.iconSize),
  elevation: const WidgetStatePropertyAll<double>(0),
);

Color _disabledFill(ColorScheme colors) =>
    colors.surfaceContainerHighest.withValues(alpha: AppLayout.disabledOpacity);

Color _disabledText(ColorScheme colors) =>
    colors.onSurfaceVariant.withValues(alpha: AppLayout.disabledOpacity);

/// Main buttons, one per screen.
FilledButtonThemeData filledButtonTheme(
  ColorScheme colors,
  TextTheme text,
) => FilledButtonThemeData(
  style: _buttonStyle(text).copyWith(
    // Null leaves the enabled colours to the kind of button.
    backgroundColor: WidgetStateProperty.resolveWith(
      (Set<WidgetState> states) =>
          states.contains(WidgetState.disabled) ? _disabledFill(colors) : null,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (Set<WidgetState> states) =>
          states.contains(WidgetState.disabled) ? _disabledText(colors) : null,
    ),
  ),
);

/// The look of a [FilledButton] that deletes something.
ButtonStyle dangerButtonStyle(BuildContext context) {
  final ColorScheme colors = Theme.of(context).colorScheme;
  return FilledButton.styleFrom(
    backgroundColor: colors.errorContainer,
    foregroundColor: colors.onErrorContainer,
  );
}

/// Second actions: flat, on the fill of controls.
ElevatedButtonThemeData elevatedButtonTheme(
  ColorScheme colors,
  TextTheme text,
) => ElevatedButtonThemeData(
  style: _buttonStyle(text).copyWith(
    backgroundColor: WidgetStateProperty.resolveWith(
      (Set<WidgetState> states) => states.contains(WidgetState.disabled)
          ? _disabledFill(colors)
          : colors.surfaceContainerHighest,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (Set<WidgetState> states) => states.contains(WidgetState.disabled)
          ? _disabledText(colors)
          : colors.onSurface,
    ),
  ),
);

/// Buttons with an outline.
OutlinedButtonThemeData outlinedButtonTheme(
  ColorScheme colors,
  TextTheme text,
) => OutlinedButtonThemeData(
  style: _buttonStyle(text).copyWith(
    side: WidgetStatePropertyAll<BorderSide>(BorderSide(color: colors.outline)),
  ),
);

/// Buttons without a fill.
TextButtonThemeData textButtonTheme(ColorScheme colors, TextTheme text) =>
    TextButtonThemeData(
      style: _buttonStyle(text).copyWith(
        minimumSize: const WidgetStatePropertyAll<Size>(
          Size.square(AppLayout.touchTarget),
        ),
      ),
    );

/// Buttons with an icon only.
IconButtonThemeData iconButtonTheme(ColorScheme colors) => IconButtonThemeData(
  style: ButtonStyle(
    minimumSize: const WidgetStatePropertyAll<Size>(
      Size.square(AppLayout.touchTarget),
    ),
    iconSize: const WidgetStatePropertyAll<double>(AppLayout.iconSize),
    shape: WidgetStatePropertyAll<OutlinedBorder>(_controlShape),
  ),
);

/// Switches with a check in the thumb while on.
SwitchThemeData switchTheme(ColorScheme colors) => SwitchThemeData(
  thumbColor: WidgetStateProperty.resolveWith(
    (Set<WidgetState> states) => states.contains(WidgetState.selected)
        ? colors.onPrimary
        : colors.outline,
  ),
  trackColor: WidgetStateProperty.resolveWith(
    (Set<WidgetState> states) => states.contains(WidgetState.selected)
        ? colors.primary
        : Colors.transparent,
  ),
  trackOutlineColor: WidgetStateProperty.resolveWith(
    (Set<WidgetState> states) => states.contains(WidgetState.selected)
        ? Colors.transparent
        : colors.outline,
  ),
  thumbIcon: WidgetStateProperty.resolveWith(
    (Set<WidgetState> states) => states.contains(WidgetState.selected)
        ? Icon(PhosphorIconsBold.check, color: colors.primary)
        : null,
  ),
);

/// Checkboxes.
CheckboxThemeData checkboxTheme(ColorScheme colors) => CheckboxThemeData(
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppLayout.checkboxRadius),
  ),
  side: BorderSide(color: colors.outline, width: AppLayout.outline),
);

/// Radio buttons: a thick ring while selected.
RadioThemeData radioTheme(ColorScheme colors) => RadioThemeData(
  innerRadius: const WidgetStatePropertyAll<double>(0),
  side: WidgetStateBorderSide.resolveWith(
    (Set<WidgetState> states) => states.contains(WidgetState.selected)
        ? _radioSide(colors.primary, width: AppLayout.radioRing)
        : _radioSide(colors.outline, width: AppLayout.outline),
  ),
);

/// A ring [AppLayout.radioRadius] wide outside, drawn around the smaller
/// circle Material uses.
BorderSide _radioSide(Color color, {required double width}) {
  const double materialRadius = 8;
  final double middle = AppLayout.radioRadius - width / 2;
  return BorderSide(
    color: color,
    width: width,
    strokeAlign: 2 * (middle - materialRadius) / width,
  );
}

/// Input fields with an outline.
InputDecorationThemeData inputDecorationTheme(
  ColorScheme colors,
  TextTheme text,
) => InputDecorationThemeData(
  // One border for all states: a field that asks for none must not get an
  // outline back from the state-specific borders.
  border: WidgetStateInputBorder.resolveWith(
    (Set<WidgetState> states) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppLayout.controlRadius),
      borderSide: _fieldSide(colors, states),
    ),
  ),
  // Adds up to AppLayout.fieldHeight, which a minimum height would also force
  // on dense fields.
  contentPadding: EdgeInsets.symmetric(
    horizontal: AppLayout.fieldPadding,
    vertical:
        (AppLayout.fieldHeight -
            text.bodyLarge!.fontSize! * text.bodyLarge!.height!) /
        2,
  ),
  hintStyle: text.bodyLarge!.copyWith(color: colors.onSurfaceVariant),
  errorStyle: text.bodyMedium!.copyWith(color: colors.error),
  errorMaxLines: 3,
);

BorderSide _fieldSide(ColorScheme colors, Set<WidgetState> states) {
  if (states.contains(WidgetState.error)) {
    return BorderSide(color: colors.error, width: AppLayout.outline);
  }
  if (states.contains(WidgetState.focused)) {
    return BorderSide(color: colors.primary, width: AppLayout.outline);
  }
  return BorderSide(color: colors.outline);
}

/// Messages at the bottom of the screen.
SnackBarThemeData snackBarTheme(ColorScheme colors, TextTheme text) =>
    SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: _controlShape,
      backgroundColor: colors.inverseSurface,
      contentTextStyle: text.message.copyWith(color: colors.onInverseSurface),
      actionTextColor: colors.onInverseSurface,
      closeIconColor: colors.onInverseSurface,
      insetPadding: const EdgeInsets.all(AppLayout.spaceMd),
    );

/// Sheets, on the page's colour in light mode and raised in dark mode.
BottomSheetThemeData bottomSheetTheme(ColorScheme colors) =>
    BottomSheetThemeData(
      backgroundColor: colors.brightness == Brightness.light
          ? colors.surface
          : colors.surfaceContainerLow,
      modalBarrierColor: appScrim,
      elevation: 0,
      modalElevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppLayout.sheetRadius),
        ),
      ),
    );

/// Dialogs.
DialogThemeData dialogTheme(ColorScheme colors, TextTheme text) =>
    DialogThemeData(
      barrierColor: appScrim,
      elevation: 0,
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyLarge,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppLayout.sheetRadius),
        side: BorderSide(color: colors.outlineVariant),
      ),
    );

/// Menus.
PopupMenuThemeData popupMenuTheme(ColorScheme colors, TextTheme text) =>
    PopupMenuThemeData(
      color: colors.surfaceContainerLow,
      shape: _controlShape.copyWith(
        side: BorderSide(color: colors.outlineVariant),
      ),
      labelTextStyle: WidgetStatePropertyAll<TextStyle>(text.bodyLarge!),
    );

/// Menus that open from a row or a button.
MenuThemeData menuTheme(ColorScheme colors) => MenuThemeData(
  style: MenuStyle(
    backgroundColor: WidgetStatePropertyAll<Color>(colors.surfaceContainerLow),
    surfaceTintColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
    elevation: const WidgetStatePropertyAll<double>(AppLayout.menuElevation),
    padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
      EdgeInsets.all(AppLayout.spaceXs),
    ),
    shape: WidgetStatePropertyAll<OutlinedBorder>(_controlShape),
    side: WidgetStatePropertyAll<BorderSide>(
      BorderSide(color: colors.outlineVariant),
    ),
  ),
);

/// Entries of those menus, the one in use filled if it [isSelected].
ButtonStyle menuItemStyle(BuildContext context, {bool isSelected = false}) {
  final ThemeData theme = Theme.of(context);
  final ColorScheme colors = theme.colorScheme;
  final Color text = isSelected ? colors.onPrimaryContainer : colors.onSurface;
  return MenuItemButton.styleFrom(
    minimumSize: const Size(0, AppLayout.touchTarget),
    padding: const EdgeInsets.symmetric(horizontal: AppLayout.fieldPadding),
    backgroundColor: isSelected ? colors.primaryContainer : null,
    foregroundColor: text,
    iconColor: text,
    textStyle: isSelected
        ? theme.textTheme.titleMedium
        : theme.textTheme.bodyLarge,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppLayout.innerRadius),
    ),
  );
}

/// Hairlines.
DividerThemeData dividerTheme(ColorScheme colors) => DividerThemeData(
  color: colors.outlineVariant,
  thickness: AppLayout.hairline,
  space: AppLayout.hairline,
);

/// Cards, without a shadow.
CardThemeData cardTheme(ColorScheme colors) => CardThemeData(
  color: colors.surfaceContainerLow,
  shadowColor: Colors.transparent,
);

/// List tiles.
ListTileThemeData listTileTheme(ColorScheme colors, TextTheme text) =>
    ListTileThemeData(
      shape: _controlShape,
      iconColor: colors.onSurfaceVariant,
      titleTextStyle: text.rowTitle,
      subtitleTextStyle: text.bodyMedium!.copyWith(
        color: colors.onSurfaceVariant,
      ),
      leadingAndTrailingTextStyle: text.titleMedium,
    );

/// Material's navigation bar.
NavigationBarThemeData navigationBarTheme(
  ColorScheme colors,
  TextTheme text, {
  required bool trueBlack,
}) => NavigationBarThemeData(
  backgroundColor: _navigationColor(colors, trueBlack: trueBlack),
  elevation: 0,
  indicatorColor: Colors.transparent,
  iconTheme: WidgetStateProperty.resolveWith(
    (Set<WidgetState> states) =>
        IconThemeData(color: _destinationColor(colors, states)),
  ),
  labelTextStyle: WidgetStateProperty.resolveWith(
    (Set<WidgetState> states) =>
        (states.contains(WidgetState.selected)
                ? text.labelMediumEmphasized!
                : text.labelMedium!)
            .copyWith(color: _destinationColor(colors, states)),
  ),
);

/// Material's navigation rail.
NavigationRailThemeData navigationRailTheme(
  ColorScheme colors,
  TextTheme text, {
  required bool trueBlack,
}) => NavigationRailThemeData(
  backgroundColor: _navigationColor(colors, trueBlack: trueBlack),
  indicatorColor: Colors.transparent,
  selectedIconTheme: IconThemeData(color: colors.primary),
  unselectedIconTheme: IconThemeData(color: colors.onSurfaceVariant),
  selectedLabelTextStyle: text.labelMediumEmphasized!.copyWith(
    color: colors.primary,
  ),
  unselectedLabelTextStyle: text.labelMedium!.copyWith(
    color: colors.onSurfaceVariant,
  ),
);

Color _navigationColor(ColorScheme colors, {required bool trueBlack}) =>
    trueBlack ? colors.surface : colors.surfaceContainerLow;

Color _destinationColor(ColorScheme colors, Set<WidgetState> states) =>
    states.contains(WidgetState.selected)
    ? colors.primary
    : colors.onSurfaceVariant;

/// Bars at the top, which keep the page's colour while it scrolls below.
AppBarTheme appBarTheme(ColorScheme colors, TextTheme text) => AppBarTheme(
  backgroundColor: colors.surface,
  surfaceTintColor: Colors.transparent,
  scrolledUnderElevation: 0,
  titleTextStyle: text.titleLarge,
);
