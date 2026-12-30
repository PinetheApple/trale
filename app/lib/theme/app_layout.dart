/// Sizes, spacing and durations of the design, in dp.
library;

import 'package:material_ui/material_ui.dart';

/// Spacing, corners and sizes shared by all screens.
abstract final class AppLayout {
  /// Gap between a label and what it belongs to.
  static const double spaceXs = 4;

  /// Gap between neighbouring controls.
  static const double spaceSm = 8;

  /// Gap between the parts of a row and around a block.
  static const double spaceMd = 12;

  /// Margin of the page.
  static const double spaceLg = 20;

  /// Gap between sections.
  static const double spaceXl = 36;

  /// Corner of buttons, fields and other controls.
  static const double controlRadius = 12;

  /// Corner of the selected part inside a control.
  static const double innerRadius = 10;

  /// Corner of the profile button.
  static const double profileRadius = 14;

  /// Corner of sheets and dialogs.
  static const double sheetRadius = 20;

  /// Corner of a checkbox.
  static const double checkboxRadius = 6;

  /// Radius of a radio button.
  static const double radioRadius = 11;

  /// Width of the ring of a selected radio button.
  static const double radioRing = 7;

  /// Smallest side of anything that can be tapped.
  static const double touchTarget = 48;

  /// Smallest height of a list row.
  static const double rowHeight = 54;

  /// Vertical padding of a list row.
  static const double rowPadding = 6;

  /// Smallest height of a button.
  static const double buttonHeight = 54;

  /// Smallest height of the step buttons below a ruler and of a field.
  static const double fieldHeight = 52;

  /// Horizontal padding of a field.
  static const double fieldPadding = 14;

  /// Smallest height of the header of a page.
  static const double headerHeight = 64;

  /// Height of the bottom navigation bar, without the system's inset.
  static const double navigationBarHeight = 84;

  /// Width of the navigation rail.
  static const double navigationRailWidth = 104;

  /// Size of an entry of the navigation.
  static const Size destinationSize = Size(72, 60);

  /// Size of the Log button in the navigation bar.
  static const Size logButtonSize = Size(92, 56);

  /// Size of the Log button in the navigation rail.
  static const Size railLogButtonSize = Size(80, 56);

  /// Side of an icon.
  static const double iconSize = 22;

  /// Side of an icon inside a button with text.
  static const double buttonIconSize = 18;

  /// Side of a chevron.
  static const double chevronSize = 16;

  /// Width of a hairline.
  static const double hairline = 1;

  /// Width of the outline of a selected control.
  static const double outline = 2;

  /// Inset of the parts of a segmented control.
  static const double segmentInset = 3;

  /// Size of the line below the selected tab.
  static const Size tabUnderline = Size(22, 3);

  /// Size of the handle of a sheet.
  static const Size sheetHandle = Size(36, 4);

  /// Opacity of what cannot be used right now.
  static const double disabledOpacity = 0.62;

  /// Widest a value gets, relative to its row.
  static const double maxValueWidth = 0.6;

  /// Text scale from which a row puts its value below its title.
  static const double stackedTextScale = 1.5;

  /// Largest text scale of the navigation, whose size is fixed.
  static const double navigationMaxTextScale = 1.3;
}

/// Sizes of the rulers.
abstract final class RulerLayout {
  /// Distance between two ticks of a ruler that sets a value.
  static const double tickSpacing = 12.875;

  /// Length of a tick, one halfway and one at a whole number.
  static const ({double minor, double medium, double major}) tickLengths = (
    minor: 18,
    medium: 28,
    major: 40,
  );

  /// Width of a tick.
  static const double tickWidth = 1.5;

  /// Width of a tick at a whole number.
  static const double majorTickWidth = 2;

  /// Length of the pointer.
  static const double pointerLength = 42;

  /// Width of the pointer.
  static const double pointerWidth = 3;

  /// Radius of the knob of the pointer.
  static const double knobRadius = 6;

  /// Distance of the centre of the knob from the edge.
  static const double knobInset = 4;

  /// Gap between the ruler and its numbers.
  static const double labelGap = 4;

  /// Size of the arrow at the trend.
  static const Size trendArrow = Size(10, 8);

  /// Gap between the numbers and the arrow at the trend.
  static const double trendGap = 8;

  /// Distance between two ticks of a ruler that shows a range.
  static const double rangeTickSpacing = 10;

  /// Tick lengths of a ruler that shows a range.
  static const ({double minor, double medium, double major}) rangeTickLengths =
      (minor: 12, medium: 20, major: 28);

  /// Height of the range behind the ticks.
  static const double rangeHeight = 26;

  /// How far the pointer reaches beyond the longest tick on either side.
  static const double rangePointerOverlap = 5;

  /// Width of the vertical ruler.
  static const double verticalWidth = 76;

  /// Tick lengths of the vertical ruler.
  static const ({double minor, double medium, double major})
  verticalTickLengths = (minor: 8, medium: 14, major: 22);

  /// Length of the pointer of the vertical ruler.
  static const double verticalPointerLength = 26;

  /// Distance of the labels from the edge of the vertical ruler.
  static const double verticalLabelInset = 30;

  /// Smallest distance between two ticks of the vertical ruler.
  static const double verticalMinTickSpacing = 4;

  /// Opacity of the lighter ticks.
  static const double lightTickOpacity = 0.75;
}

/// Durations of animations.
abstract final class AppMotion {
  /// A ruler gliding to a new value.
  static const Duration glide = Duration(milliseconds: 250);

  /// A sheet opening.
  static const Duration sheetOpen = Duration(milliseconds: 250);

  /// A sheet closing.
  static const Duration sheetClose = Duration(milliseconds: 200);
}

/// [duration], or none if the system asks for reduced motion.
Duration motionDuration(BuildContext context, Duration duration) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
