import 'package:material_ui/material_ui.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/weight_goal.dart';

/// Where the trend is going.
enum TrendDirection {
  /// Towards a lower weight.
  down,

  /// Neither, see [steadyWeeklyChange].
  steady,

  /// Towards a higher weight.
  up;

  /// The direction of a trend at [weight] that changes by [slope] kg a day.
  factory TrendDirection.of({required double slope, required double weight}) {
    final double weekly = slope * DateTime.daysPerWeek / weight;
    if (weekly.abs() < steadyWeeklyChange) {
      return steady;
    }
    return weekly < 0 ? down : up;
  }
}

/// Where today's reading is, seen from the trend.
enum ReadingPlace {
  /// Above the trend.
  higher,

  /// Below the trend.
  lower,
}

/// What the sentence of the day says; its words are in the localizations.
@immutable
sealed class DailySentence {
  const DailySentence();
}

/// The trend needs [daysLeft] more days with entries.
class StartingSentence extends DailySentence {
  /// Creates the sentence.
  const StartingSentence({required this.daysLeft});

  /// Days with entries until the trend shows.
  final int daysLeft;

  /// Whether there is only one day with entries yet.
  bool get isFirstDay => daysLeft == trendFirstDays - 1;
}

/// The last entry is too old to continue the trend.
class WelcomeBackSentence extends DailySentence {
  /// Creates the sentence.
  const WelcomeBackSentence();
}

/// The trend is inside the [range] of the maintain goal.
class InRangeSentence extends DailySentence {
  /// Creates the sentence.
  const InRangeSentence({required this.range, required this.days});

  /// The range to stay in.
  final TargetRange range;

  /// Days in a row the trend has been inside, today included.
  final int days;
}

/// The trend is outside the [range] of the maintain goal.
class OutOfRangeSentence extends DailySentence {
  /// Creates the sentence.
  const OutOfRangeSentence({
    required this.range,
    required this.isAbove,
    required this.direction,
  });

  /// The range to stay in.
  final TargetRange range;

  /// Whether the trend is above the range, otherwise below.
  final bool isAbove;

  /// Where the trend is going.
  final TrendDirection direction;
}

/// The trend is at the target of a lose or gain goal, or past it.
class GoalReachedSentence extends DailySentence {
  /// Creates the sentence.
  const GoalReachedSentence({required this.target});

  /// The target weight in kg.
  final double target;
}

/// Where the trend is going, and today's reading if it points elsewhere.
class TrendSentence extends DailySentence {
  /// Creates the sentence.
  const TrendSentence({
    required this.direction,
    required this.isContinued,
    this.reading,
  });

  /// Where the trend is going.
  final TrendDirection direction;

  /// Whether it was going there a week ago too.
  final bool isContinued;

  /// Today's reading, null if there is none or it agrees with the trend.
  final ReadingPlace? reading;
}

/// What the sentence of the day depends on; weights are in kg.
typedef SentenceInput = ({
  /// Days with entries, counted up to [trendFirstDays].
  int measuredDays,

  /// Days since the last entry.
  int daysSinceEntry,

  /// The trend today, and its change per day now and a week ago.
  double trend,
  double slope,
  double slopeWeekAgo,

  /// The last reading of today.
  double? readingToday,

  /// The goal, whose target is null without one.
  WeightGoal goal,
  double? target,

  /// Days in a row the trend has been inside the target range.
  int daysInRange,
});

/// The sentence of the day: the first rule that applies.
DailySentence dailySentence(SentenceInput input) {
  if (input.measuredDays < trendFirstDays) {
    return StartingSentence(daysLeft: trendFirstDays - input.measuredDays);
  }
  if (input.daysSinceEntry > trendMaxGapDays) {
    return const WelcomeBackSentence();
  }
  final TrendDirection direction = TrendDirection.of(
    slope: input.slope,
    weight: input.trend,
  );
  if (input.target case final double target) {
    final TargetRange range = input.goal.range(target);
    final bool isInside = range.contains(input.trend);
    if (input.goal == WeightGoal.maintain) {
      return isInside
          ? InRangeSentence(range: range, days: input.daysInRange)
          : OutOfRangeSentence(
              range: range,
              isAbove: input.trend > range.upper,
              direction: direction,
            );
    }
    if (isInside) {
      return GoalReachedSentence(target: target);
    }
  }
  return TrendSentence(
    direction: direction,
    isContinued:
        direction ==
        TrendDirection.of(slope: input.slopeWeekAgo, weight: input.trend),
    reading: _surprise(input.readingToday, input.trend, direction),
  );
}

/// Where [reading] is if it could be mistaken for a turn of the [trend].
ReadingPlace? _surprise(
  double? reading,
  double trend,
  TrendDirection direction,
) {
  if (reading == null ||
      (reading - trend).abs() < notableReadingDistance * trend) {
    return null;
  }
  final ReadingPlace place = reading > trend
      ? ReadingPlace.higher
      : ReadingPlace.lower;
  return switch ((place, direction)) {
    (ReadingPlace.higher, TrendDirection.up) => null,
    (ReadingPlace.lower, TrendDirection.down) => null,
    _ => place,
  };
}
