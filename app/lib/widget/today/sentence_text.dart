import 'package:trale/core/daily_sentence.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/weight_texts.dart';

/// Puts the sentence of the day in words.
extension SentenceText on DailySentence {
  /// The words, with weights as in the settings of [notifier].
  String text(AppLocalizations l10n, TraleNotifier notifier) => switch (this) {
    StartingSentence(isFirstDay: true) => l10n.trendStart,
    StartingSentence(:final int daysLeft) => l10n.trendSoon(count: daysLeft),
    WelcomeBackSentence() => l10n.welcomeBack,
    final InRangeSentence sentence when sentence.days > 1 => l10n.inRangeSince(
      range: notifier.rangeText(l10n, sentence.range),
      days: sentence.days,
    ),
    final InRangeSentence sentence => l10n.inRange(
      range: notifier.rangeText(l10n, sentence.range),
    ),
    final OutOfRangeSentence sentence when sentence.isAbove => l10n.aboveRange(
      range: notifier.rangeText(l10n, sentence.range),
      direction: sentence.direction.name,
    ),
    final OutOfRangeSentence sentence => l10n.belowRange(
      range: notifier.rangeText(l10n, sentence.range),
      direction: sentence.direction.name,
    ),
    GoalReachedSentence(:final double target) => l10n.goalReached(
      weight: notifier.weightText(target, trailingZeros: false),
    ),
    final TrendSentence sentence => <String>[
      ?_reading(l10n, sentence.reading),
      _trend(l10n, sentence),
    ].join(' '),
  };

  String? _reading(AppLocalizations l10n, ReadingPlace? reading) =>
      switch (reading) {
        ReadingPlace.higher => l10n.readingHigher,
        ReadingPlace.lower => l10n.readingLower,
        null => null,
      };

  String _trend(AppLocalizations l10n, TrendSentence sentence) =>
      switch ((sentence.direction, sentence.isContinued)) {
        (TrendDirection.down, false) => l10n.trendDown,
        (TrendDirection.down, true) => l10n.trendStillDown,
        (TrendDirection.steady, false) => l10n.trendSteady,
        (TrendDirection.steady, true) => l10n.trendStillSteady,
        (TrendDirection.up, false) => l10n.trendUp,
        (TrendDirection.up, true) => l10n.trendStillUp,
      };
}
