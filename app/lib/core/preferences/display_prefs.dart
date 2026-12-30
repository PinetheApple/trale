part of '../preferences.dart';

/// Extension grouping display_prefs settings on [Preferences].
///
/// [firstDay] and [datePrintFormat] are now owned by
/// [QPDisplayPrefsExtension] on [QPPreferences].
extension DisplayPrefsExtension on Preferences {
  /// get zoom level
  ZoomLevel get zoomLevel => prefs.getInt('zoomLevel')!.toZoomLevel()!;

  /// set zoom Level
  set zoomLevel(ZoomLevel level) => prefs.setInt('zoomLevel', level.index);

  /// Whether a wave runs through the measurements in the chart now and then.
  bool get animatedMeasurements => prefs.getBool('animatedMeasurements')!;

  /// Sets whether a wave runs through the measurements in the chart.
  set animatedMeasurements(bool value) =>
      prefs.setBool('animatedMeasurements', value);

  /// Whether the chart draws animated measurements as spinning, morphing
  /// shapes.
  bool get expressiveShapes => prefs.getBool('expressiveShapes')!;

  /// Set whether the chart draws measurements as expressive shapes.
  set expressiveShapes(bool value) => prefs.setBool('expressiveShapes', value);

  /// Whether the chart shows faint stripes between the weights of its axis.
  bool get chartStripes => prefs.getBool('chartStripes')!;

  /// Sets whether the chart shows faint stripes between the weights of its
  /// axis.
  set chartStripes(bool show) => prefs.setBool('chartStripes', show);

  /// Whether the physiological model's chart draws the trend as a line with
  /// its predictive band.
  bool get scientificChart => prefs.getBool('scientificChart')!;

  /// Sets whether the physiological model's chart draws the trend as a line
  /// with its predictive band.
  set scientificChart(bool enabled) =>
      prefs.setBool('scientificChart', enabled);

  /// Whether the app shows the trend only and hides what the scale read.
  bool get trendOnly => prefs.getBool('trendOnly')!;

  /// Sets whether the app hides what the scale read.
  set trendOnly(bool value) => prefs.setBool('trendOnly', value);

  /// Whether the widgets show their numbers only after a tap.
  bool get hidesWidgetNumbers => prefs.getBool('hidesWidgetNumbers')!;

  /// Sets whether the widgets show their numbers only after a tap.
  set hidesWidgetNumbers(bool value) =>
      prefs.setBool('hidesWidgetNumbers', value);

  /// Rows below the chart of Today, from top to bottom.
  List<TodayRow> get todayRows =>
      decodeTodayRows(prefs.getString('todayRows')!);

  /// Sets the rows below the chart of Today.
  set todayRows(List<TodayRow> rows) =>
      prefs.setString('todayRows', encodeTodayRows(rows));
}
