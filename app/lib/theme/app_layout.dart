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

  /// Width of a menu.
  static const double menuWidth = 220;

  /// Height of a menu above the page.
  static const double menuElevation = 8;

  /// Side of an icon.
  static const double iconSize = 22;

  /// Side of an icon inside a button with text.
  static const double buttonIconSize = 18;

  /// Side of a chevron.
  static const double chevronSize = 16;

  /// Side of the colour of a palette.
  static const double swatchSize = 36;

  /// Side of the icon of the app on the page about it.
  static const double appIconSize = 64;

  /// Width of the list of the settings beside their page.
  static const double settingsListWidth = 360;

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

  /// Widest a page of one column gets.
  static const double maxContentWidth = 640;

  /// Shares of the width that Today and the diary beside it get.
  static const ({int main, int side}) paneFlex = (main: 9, side: 7);

  /// Width of the day in front of a diary entry.
  static const double diaryDayWidth = 52;

  /// Smallest height of a diary entry.
  static const double diaryRowHeight = 60;

  /// Vertical padding of a diary entry.
  static const double diaryRowPadding = 9;

  /// Smallest height of the buttons below a diary entry.
  static const double smallButtonHeight = 50;

  /// Smallest height of a key of the keypad.
  static const double keyHeight = 56;

  /// Gap between the keys of the keypad.
  static const double keyGap = 6;

  /// Smallest height of a message at the bottom of the screen.
  static const double messageHeight = 56;

  /// Side of the dot at a day with an entry.
  static const double calendarDot = 4;

  /// Distance of that dot from the bottom of its day.
  static const double calendarDotInset = 7;

  /// Width of the caret in a number that is typed.
  static const double caretWidth = 3;

  /// Height of the caret, relative to the font size.
  static const double caretHeight = 0.8;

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

/// Sizes of the chart of the trend.
abstract final class ChartLayout {
  /// Height of the chart.
  static const double height = 296;

  /// Space above the highest weight.
  static const double topPadding = 12;

  /// Smallest space below the lowest weight, which the dates are in.
  static const double bottomPadding = 30;

  /// Gap above and below the dates.
  static const ({double above, double below}) dateGaps = (above: 10, below: 4);

  /// Width of the line of the trend.
  static const double trendWidth = 3.5;

  /// Radius of the end of the trend, and the width of the ring around it.
  static const ({double radius, double ring}) trendEnd = (
    radius: 6.5,
    ring: 2.5,
  );

  /// Radius of a reading.
  static const double readingRadius = 2.7;

  /// Radius of a reading while the days are closer than [denseDayWidth].
  static const double denseReadingRadius = 2;

  /// Width of a day below which the readings get smaller.
  static const double denseDayWidth = 3;

  /// Opacity of the readings.
  static const double readingOpacity = 0.62;

  /// Width of the line of the plan.
  static const double planWidth = 1.5;

  /// Dashes of the line of the plan.
  static const ({double length, double gap}) planDash = (length: 6, gap: 5);

  /// Least width a date gets on the time axis.
  static const double minDateWidth = 48;

  /// Least the weights of the chart cover, in kg.
  static const double minSpanKg = 2;

  /// Height of the chart above the settings it shows.
  static const double previewHeight = 210;

  /// Smallest height of the window, relative to that chart, that keeps it in
  /// view while the settings scroll.
  static const double pinnedPreviewRatio = 3;

  /// How far the grid goes on after the last day, before its numbers.
  static const double axisInset = 14;

  /// Gap between the grid and its numbers.
  static const double axisGap = 8;

  /// Least distance of two lines of a grid with numbers.
  static const double minAxisSpacing = 44;

  /// Opacity of the range readings are expected in.
  static const double bandOpacity = 0.7;

  /// Opacity of every other stripe between the lines of the grid.
  static const double stripeOpacity = 0.6;

  /// Width of the line at the chosen day.
  static const double selectionWidth = 1.5;

  /// Size of a mark of the legend.
  static const Size legendMark = Size(18, 4);

  /// Height of the bars of the weekdays above and below their line.
  static const double weekdayBarHeight = 34;

  /// Share of its column that the bar of a weekday is wide.
  static const double weekdayBarWidth = 0.5;
}

/// Sizes of the body measurements.
abstract final class BodyLayout {
  /// Smallest height of a measurement in the list.
  static const double rowHeight = 84;

  /// Smallest width of a value in the list, so that the charts line up.
  static const double valueWidth = 100;

  /// Size of the small chart of a measurement.
  static const Size sparkline = Size(96, 44);

  /// Width of the line of the small chart.
  static const double sparklineWidth = 3;

  /// Radius of the end of the small chart.
  static const double sparklineEnd = 3.5;

  /// Width of the gap around that end.
  static const double sparklineRing = 2;

  /// Height of the chart of a measurement.
  static const double chartHeight = 250;

  /// Least the values of the chart cover, in their unit.
  static const double chartMinSpan = 2;

  /// Radius of an entry in the chart, and the width of the ring it is.
  static const ({double radius, double ring}) entryDot = (radius: 4, ring: 2);

  /// Least distance between entries that are drawn as dots.
  static const double minDotSpacing = 14;

  /// Size of the drawing of a tape measure.
  static const Size tape = Size(348, 150);

  /// Width of the tape.
  static const double tapeWidth = 26;

  /// Width of the field for a measurement.
  static const double fieldWidth = 120;
}

/// Sizes of the ruler from the start to the goal.
abstract final class GoalLayout {
  /// Height of the ruler.
  static const double height = 320;

  /// Length of a tick, and of one at a round number.
  static const ({double minor, double major}) tickLengths = (
    minor: 14,
    major: 30,
  );

  /// Width of the bar along the way that is covered.
  static const double barWidth = 4;

  /// How far the line of the trend begins before the ruler.
  static const double lineOverhang = 8;

  /// Distance of the marks from the start of the ruler.
  static const double markInset = 38;

  /// Side of the icon of a mark.
  static const double markSize = 20;
}

/// Durations of animations.
abstract final class AppMotion {
  /// A ruler gliding to a new value.
  static const Duration glide = Duration(milliseconds: 250);

  /// A sheet opening.
  static const Duration sheetOpen = Duration(milliseconds: 250);

  /// A sheet closing.
  static const Duration sheetClose = Duration(milliseconds: 200);

  /// How long a button that cannot be undone waits before it reacts.
  static const Duration dangerDelay = Duration(seconds: 1);

  /// How long a message with a way back stays.
  static const Duration message = Duration(seconds: 8);
}

/// [duration], or none if the system asks for reduced motion.
Duration motionDuration(BuildContext context, Duration duration) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
