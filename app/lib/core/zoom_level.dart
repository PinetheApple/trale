/// zoom level for line chart in [month]
enum ZoomLevel {
  /// one month.
  one,

  /// Two months.
  two,

  /// Six months.
  six,

  /// One year.
  year,

  /// Two years.
  twoYear,

  /// Four years.
  fourYear,

  /// All time.
  all,
}

/// extend zoom levels
extension ZoomLevelExtension on ZoomLevel {
  /// The window length in months, null for all time.
  int? get months => <ZoomLevel, int?>{
    ZoomLevel.one: 1,
    ZoomLevel.two: 2,
    ZoomLevel.six: 6,
    ZoomLevel.year: 12,
    ZoomLevel.twoYear: 24,
    ZoomLevel.fourYear: 48,
    ZoomLevel.all: null,
  }[this];

  /// The window length in days, null for all time.
  int? get days {
    final int? months = this.months;
    return months == null ? null : months * _daysPerMonth;
  }

  static const int _daysPerMonth = 30;

  /// The windows Today offers for a diary of [span] days: up to half a year
  /// always, a longer one once there are entries to fill it.
  static List<ZoomLevel> offered(int span) => <ZoomLevel>[
    for (final ZoomLevel level in ZoomLevel.values)
      if (level.index <= ZoomLevel.six.index ||
          (level.days ?? span) <= span ||
          level == ZoomLevel.all)
        level,
  ];
}

/// convert units to string
extension ZoomLevelParsing on int {
  /// convert number to difficulty
  ZoomLevel? toZoomLevel() =>
      this < ZoomLevel.values.length ? ZoomLevel.values[this] : null;
}
