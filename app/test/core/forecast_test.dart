import 'package:flutter_test/flutter_test.dart';
import 'package:trale/core/forecast.dart';
import 'package:trale/core/weight_goal.dart';

void main() {
  /// A loss from 81 kg to 78 kg at [pace] kg a day, which was [recent] lately.
  GoalForecast forecast({
    double weight = 81,
    double pace = -0.03,
    List<double> recent = const <double>[-0.02, -0.03, -0.04],
  }) => forecastGoal(
    range: WeightGoal.lose.range(78),
    weight: weight,
    pace: pace,
    recentPaces: recent,
  );

  test('covers the paces one standard deviation around the current one', () {
    // 3 kg at 0.04 and at 0.02 kg a day.
    final ForecastRange range = forecast() as ForecastRange;

    expect(range.earliest, closeTo(75, 1));
    expect(range.latest, closeTo(150, 1));
  });

  test('never promises a day, however steady the pace was', () {
    final ForecastRange range =
        forecast(recent: const <double>[-0.03, -0.03, -0.03]) as ForecastRange;

    expect(range.earliest, 91);
    expect(range.latest, 112);
  });

  test('has no end where the slow side does not get there', () {
    final ForecastRange range =
        forecast(recent: const <double>[0.02, -0.03, -0.08]) as ForecastRange;

    expect(range.earliest, 38);
    expect(range.latest, isNull);
  });

  test('says when there is no range to give', () {
    expect(forecast(weight: 77.9), isA<ForecastReached>());
    expect(
      forecast(recent: const <double>[-0.03, -0.03]),
      isA<ForecastTooEarly>(),
    );
    expect(forecast(pace: 0.03), isA<ForecastNotHeading>());
    expect(forecast(weight: 178), isA<ForecastTooFar>());
  });
}
