part of '../trale_notifier.dart';

/// Extension on [TraleNotifier] holding theme and visual display state.
///
/// [themeMode], [isAmoled], [contrastLevel] and [schemeVariant] are inherited
/// from [QPNotifier] / [QPThemeStateExtension].
extension ThemeStateExtension on TraleNotifier {
  /// Colour palette.
  Palette get palette => _prefs.palette;

  /// Sets the colour palette.
  set palette(Palette value) {
    if (value != palette) {
      _prefs.palette = value;
      notify;
    }
  }

  /// The app's light theme, replacing the one of quantumphysique.
  ThemeData get lightTheme => themeOf(palette, Brightness.light);

  /// The app's dark theme, replacing the one of quantumphysique.
  ThemeData get darkTheme => themeOf(palette, Brightness.dark);

  /// The theme [palette] has with the other settings as they are.
  ThemeData themeOf(Palette palette, Brightness brightness) => appTheme(
    QPTheme(
      seedColor: seedOf(palette),
      brightness: brightness,
      schemeVariant: schemeVariant.toDynamicSchemeVariant,
      contrast: contrastLevel.contrast,
      isAmoled: isAmoled,
      systemColors: palette == Palette.system ? systemColors : null,
    ),
    ownAccent: palette == Palette.standard,
  );

  /// Current zoom level.
  ZoomLevel get zoomLevel => _prefs.zoomLevel;

  /// Sets the zoom level.
  set zoomLevel(ZoomLevel level) {
    if (level != zoomLevel) {
      _prefs.zoomLevel = level;
      notify;
    }
  }

  /// Advance to the next zoom level.
  void nextZoomLevel() {
    final ZoomLevel newLevel = _prefs.zoomLevel.next;
    if (newLevel != _prefs.zoomLevel) {
      _prefs.zoomLevel = newLevel;
      notify;
    }
  }

  /// Zoom out one step.
  void zoomOut() {
    final ZoomLevel newLevel = _prefs.zoomLevel.zoomOut;
    if (newLevel != _prefs.zoomLevel) {
      _prefs.zoomLevel = newLevel;
      notify;
    }
  }

  /// Whether a wave runs through the measurements in the chart now and then.
  bool get animatedMeasurements => _prefs.animatedMeasurements;

  /// Sets whether a wave runs through the measurements in the chart.
  set animatedMeasurements(bool value) {
    if (value != _prefs.animatedMeasurements) {
      _prefs.animatedMeasurements = value;
      notify;
    }
  }

  /// Whether the chart draws animated measurements as spinning, morphing
  /// shapes.
  bool get expressiveShapes => _prefs.expressiveShapes;

  /// Set whether the chart draws measurements as expressive shapes.
  set expressiveShapes(bool value) {
    if (value != _prefs.expressiveShapes) {
      _prefs.expressiveShapes = value;
      notify;
    }
  }

  /// Zoom in one step.
  void zoomIn() {
    final ZoomLevel newLevel = _prefs.zoomLevel.zoomIn;
    if (newLevel != _prefs.zoomLevel) {
      _prefs.zoomLevel = newLevel;
      notify;
    }
  }

  /// Whether the chart shows faint stripes between the weights of its axis.
  bool get chartStripes => _prefs.chartStripes;

  /// Sets whether the chart shows faint stripes between the weights of its
  /// axis.
  set chartStripes(bool show) {
    if (chartStripes != show) {
      _prefs.chartStripes = show;
      notify;
    }
  }

  /// Whether the physiological model's chart draws the trend as a line with
  /// its predictive band.
  bool get scientificChart => _prefs.scientificChart;

  /// Sets whether the physiological model's chart draws the trend as a line
  /// with its predictive band.
  set scientificChart(bool enabled) {
    if (scientificChart != enabled) {
      _prefs.scientificChart = enabled;
      notify;
    }
  }

  /// Whether the scientific chart is available: only the physiological model
  /// has a predictive band, and only around a smoothed curve.
  bool get scientificChartAvailable =>
      physiologicalModel &&
      (autoStrength || interpolStrength != InterpolStrength.none);

  /// Whether the charts show the range readings are expected in.
  bool get showsBand =>
      scientificChart && scientificChartAvailable && !trendOnly;

  /// Whether the app shows the trend only and hides what the scale read.
  bool get trendOnly => _prefs.trendOnly;

  /// Sets whether the app hides what the scale read.
  set trendOnly(bool value) {
    if (trendOnly != value) {
      _prefs.trendOnly = value;
      notify;
    }
  }

  /// Rows below the chart of Today, from top to bottom.
  List<TodayRow> get todayRows => _prefs.todayRows;

  /// Sets the rows below the chart of Today.
  set todayRows(List<TodayRow> rows) {
    if (!listEquals(todayRows, rows)) {
      _prefs.todayRows = rows;
      notify;
    }
  }
}
