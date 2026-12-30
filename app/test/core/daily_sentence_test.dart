import 'package:flutter_test/flutter_test.dart';
import 'package:trale/core/daily_sentence.dart';
import 'package:trale/core/weight_goal.dart';

void main() {
  DailySentence sentence({
    int measuredDays = 3,
    int daysSinceEntry = 0,
    double trend = 80,
    double weeklyChange = -0.3,
    double weeklyChangeBefore = -0.3,
    double? readingToday,
    WeightGoal goal = WeightGoal.lose,
    double? target,
    int daysInRange = 0,
  }) => dailySentence((
    measuredDays: measuredDays,
    daysSinceEntry: daysSinceEntry,
    trend: trend,
    slope: weeklyChange / 7,
    slopeWeekAgo: weeklyChangeBefore / 7,
    readingToday: readingToday,
    goal: goal,
    target: target,
    daysInRange: daysInRange,
  ));

  TrendSentence trendSentence({
    double weeklyChange = -0.3,
    double weeklyChangeBefore = -0.3,
    double? readingToday,
    WeightGoal goal = WeightGoal.lose,
    double? target,
  }) =>
      sentence(
            weeklyChange: weeklyChange,
            weeklyChangeBefore: weeklyChangeBefore,
            readingToday: readingToday,
            goal: goal,
            target: target,
          )
          as TrendSentence;

  test('counts the days until there is a trend', () {
    final StartingSentence first =
        sentence(measuredDays: 1) as StartingSentence;
    expect((first.daysLeft, first.isFirstDay), (2, true));
    final StartingSentence second =
        sentence(measuredDays: 2) as StartingSentence;
    expect((second.daysLeft, second.isFirstDay), (1, false));
  });

  test('welcomes back after more than a week without entries', () {
    expect(sentence(daysSinceEntry: 7), isA<TrendSentence>());
    expect(sentence(daysSinceEntry: 8), isA<WelcomeBackSentence>());
  });

  test('says where the trend is going and whether it did before', () {
    final TrendSentence losing = trendSentence();
    expect(losing.direction, TrendDirection.down);
    expect(losing.isContinued, isTrue);

    final TrendSentence turned = trendSentence(weeklyChange: 0.3);
    expect(turned.direction, TrendDirection.up);
    expect(turned.isContinued, isFalse);

    // Less than 0.1 % of 80 kg.
    expect(trendSentence(weeklyChange: 0.07).direction, TrendDirection.steady);
  });

  test('mentions a reading only if it points away from the trend', () {
    expect(trendSentence(readingToday: 80.6).reading, ReadingPlace.higher);
    expect(trendSentence(readingToday: 80.1).reading, isNull);
    expect(trendSentence(readingToday: 79.4).reading, isNull);
    expect(
      trendSentence(weeklyChange: 0.3, readingToday: 79.4).reading,
      ReadingPlace.lower,
    );
  });

  test('says when the trend is at the target or past it', () {
    expect(sentence(target: 78), isA<TrendSentence>());
    expect(sentence(target: 80.5), isA<GoalReachedSentence>());
    expect(
      sentence(goal: WeightGoal.gain, target: 82, weeklyChange: 0.3),
      isA<TrendSentence>(),
    );
    expect(
      sentence(goal: WeightGoal.gain, target: 79, weeklyChange: 0.3),
      isA<GoalReachedSentence>(),
    );
  });

  test('says whether the trend is inside the range to hold', () {
    final InRangeSentence inside =
        sentence(goal: WeightGoal.maintain, target: 80, daysInRange: 12)
            as InRangeSentence;
    expect(inside.days, 12);

    final OutOfRangeSentence above =
        sentence(goal: WeightGoal.maintain, target: 75) as OutOfRangeSentence;
    expect((above.isAbove, above.direction), (true, TrendDirection.down));
    final OutOfRangeSentence below =
        sentence(goal: WeightGoal.maintain, target: 85) as OutOfRangeSentence;
    expect(below.isAbove, isFalse);
  });
}
