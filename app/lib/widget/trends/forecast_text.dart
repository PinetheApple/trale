import 'package:trale/core/date_words.dart';
import 'package:trale/core/forecast.dart';
import 'package:trale/core/l10n_extension.dart';

/// Days of the first and of the first two thirds of a month.
const ({int early, int middle}) _thirds = (early: 10, middle: 20);

/// Days ahead from which the name of a month alone could mean this year's.
const int _daysWithoutYear = 300;

/// Puts a [GoalForecast] in words, no finer than a third of a month.
extension ForecastText on GoalForecast {
  /// The words, such as 'late Apr to early Jun'.
  String text(AppLocalizations l10n, DateWords words) => switch (this) {
    ForecastReached() => l10n.reached,
    ForecastTooEarly() => l10n.notEnoughEntries,
    ForecastNotHeading() => l10n.notAtThisPace,
    ForecastTooFar() => l10n.forecastTooFar,
    ForecastRange(:final int earliest, :final int? latest) => _range(
      l10n,
      _partOfMonth(l10n, words, earliest),
      latest == null ? null : _partOfMonth(l10n, words, latest),
    ),
  };

  String _range(AppLocalizations l10n, String from, String? to) => to == null
      ? l10n.forecastOpen(from: from)
      : from == to
      ? from
      : l10n.dayRange(from: from, to: to);

  String _partOfMonth(AppLocalizations l10n, DateWords words, int days) {
    final DateTime day = dayAfter(words.today, days);
    final String month = words.monthName(
      day,
      withYear: days > _daysWithoutYear,
    );
    return day.day <= _thirds.early
        ? l10n.monthEarly(month: month)
        : day.day <= _thirds.middle
        ? l10n.monthMiddle(month: month)
        : l10n.monthLate(month: month);
  }
}
