import 'package:trale/core/date_words.dart';
import 'package:trale/core/iso_day.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/weight_texts.dart';

/// Writes milestones in the unit of the user.
extension MilestoneTexts on TraleNotifier {
  /// A weight to reach, such as '80 kg'.
  String markText(double weight) => weightText(weight, trailingZeros: false);

  /// What the diary calls [milestone], such as 'Trend passed 82 kg'.
  String milestoneTitle(AppLocalizations l10n, Milestone milestone) =>
      milestone.isGoal
      ? l10n.trendPassedGoal(weight: markText(milestone.weight))
      : l10n.trendPassed(weight: markText(milestone.weight));

  /// Which one [milestone] is, such as 'Second milestone, 3.7 kg since your
  /// start'.
  String milestonePlace(AppLocalizations l10n, Milestone milestone) {
    final int number =
        MilestoneDatabase()
            .since(milestone.startDay)
            .indexWhere((Milestone other) => other.weight == milestone.weight) +
        1;
    return <String>[
      if (!milestone.isGoal)
        l10n.milestoneNumber(number: 'n$number', count: number),
      l10n.weightSinceStart(
        weight: distanceText(milestone.weight - milestone.startWeight),
      ),
    ].join(', ');
  }

  /// The sentence on the page of [milestone].
  String milestoneSentence(
    AppLocalizations l10n,
    DateWords words,
    Milestone milestone,
  ) {
    final DateTime day = localDay(milestone.day);
    final DateTime start = localDay(milestone.startDay);
    final String weight = markText(milestone.weight);
    final String startWeight = weightText(
      milestone.startWeight,
      showUnit: false,
    );
    return <String>[
      if (daysBetween(day, words.today) == 0)
        l10n.milestoneToday(weight: weight)
      else
        l10n.milestoneOnDay(weight: weight, day: words.day(day)),
      if (start.year == day.year && start.month == day.month)
        l10n.startedOnDay(weight: startWeight, day: words.day(start))
      else
        l10n.startedInMonth(weight: startWeight, month: words.fullMonth(start)),
    ].join(' ');
  }
}
