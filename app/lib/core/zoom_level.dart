import 'dart:math';

import 'package:ml_linalg/linalg.dart';

import 'package:trale/core/constants.dart';
import 'package:trale/core/measurement_interpolation.dart';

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

  /// The window length in milliseconds, negative for all time.
  double get _rangeInMilliseconds => (days ?? -1) * dayInMs.toDouble();

  /// The windows Today offers for a diary of [span] days: up to half a year
  /// always, a longer one once there are entries to fill it.
  static List<ZoomLevel> offered(int span) => <ZoomLevel>[
    for (final ZoomLevel level in ZoomLevel.values)
      if (level.index <= ZoomLevel.six.index ||
          (level.days ?? span) <= span ||
          level == ZoomLevel.all)
        level,
  ];

  /// get range
  double get rangeInMilliseconds => maxX - minX;

  /// get next zoom level
  ZoomLevel get next {
    if (this == ZoomLevel.all) {
      return ZoomLevel.one;
    }
    return zoomOut;
  }

  /// zoom out
  ZoomLevel get zoomOut {
    /// if already at all return all
    if (this == ZoomLevel.all) {
      return ZoomLevel.all;
    }
    final ZoomLevel nextLevel = ZoomLevel.values[index + 1];

    /// if range of measurements to short show all available
    if ((_times.last - _times.first).abs() < nextLevel._rangeInMilliseconds) {
      return nextLevel.zoomOut;
    }
    return nextLevel;
  }

  /// zoom in
  ZoomLevel get zoomIn {
    /// if already at all return all
    if (this == ZoomLevel.one) {
      return ZoomLevel.one;
    }
    final ZoomLevel nextLevel = ZoomLevel.values[index - 1];

    /// if range of measurements to short show all available
    if ((_times.last - _times.first).abs() < nextLevel._rangeInMilliseconds) {
      return nextLevel.zoomIn;
    }
    return nextLevel;
  }

  /// get maxX value in [ms]
  double get maxX => _times.last;

  /// get minX vale in [ms]
  double get minX {
    if (this == ZoomLevel.all) {
      return _times.first;
    }
    return max(_times.first, maxX - _rangeInMilliseconds);
  }

  /// get measurements to estimate range, maxX, and minX
  Vector get _times {
    final Vector times = MeasurementInterpolation().times;
    if (times.isEmpty) {
      final double now = DateTime.now().millisecondsSinceEpoch.toDouble();
      return Vector.fromList(<double>[now]);
    }
    return times;
  }

  /// get string expression
  String get name => toString().split('.').last;
}

/// convert units to string
extension ZoomLevelParsing on int {
  /// convert number to difficulty
  ZoomLevel? toZoomLevel() =>
      this < ZoomLevel.values.length ? ZoomLevel.values[this] : null;
}
