import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart'
    show QPThemeStateExtension;
import 'package:trale/core/app_texts.dart';
import 'package:trale/core/daily_sentence.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/iso_day.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/trend_chart_data.dart';
import 'package:trale/core/units.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/weight_texts.dart';

/// Days before the last one that the chart of a widget shows.
const int _chartDays = 60;

/// Decimals of the weights in the chart of a widget.
const int _chartDecimals = 3;

/// What the widgets show from [today] on, as JSON.
///
/// One item for every day until the numbers stay the same, so that the native
/// side needs no engine at midnight to show the next one.
String widgetContent(
  TraleNotifier notifier,
  AppTexts texts, {
  required DateTime today,
}) {
  final AppLocalizations l10n = texts.l10n;
  final List<TodaySummary> days = _daysFrom(notifier, today);
  final bool hasNumber = switch (days.first.state) {
    TodayState.empty => false,
    TodayState.starting => !notifier.trendOnly,
    TodayState.gap || TodayState.current => true,
  };
  return jsonEncode(<String, Object?>{
    'isHidden': notifier.hidesWidgetNumbers,
    'prompt': days.first.state == TodayState.empty
        ? l10n.logFirstWeight
        : l10n.logWeight,
    'trend': l10n.rulerTrend,
    'tapToShow': l10n.tapToShow,
    'log': l10n.logAction,
    'logWeight': l10n.logWeight,
    if (hasNumber)
      'days': <Map<String, Object?>>[
        for (final TodaySummary day in days) _day(notifier, texts, day),
      ],
    if (hasNumber && days.first.state != TodayState.starting)
      'chart': _chart(notifier, days),
  });
}

List<TodaySummary> _daysFrom(TraleNotifier notifier, DateTime today) {
  final List<TodaySummary> days = <TodaySummary>[];
  do {
    days.add(TodaySummary.of(notifier, today: dayAfter(today, days.length)));
  } while (days.last.state == TodayState.current);
  return days;
}

Map<String, Object?> _day(
  TraleNotifier notifier,
  AppTexts texts,
  TodaySummary day,
) {
  final AppLocalizations l10n = texts.l10n;
  final String label = switch (day.state) {
    TodayState.empty || TodayState.current => l10n.rulerTrend,
    TodayState.gap => l10n.trendOnDay(day: texts.words.shortDay(day.trendDay!)),
    TodayState.starting => switch (day.sentence) {
      StartingSentence(isFirstDay: true) => l10n.firstReading,
      _ => l10n.lastReading,
    },
  };
  return <String, Object?>{
    'day': isoDay(day.today),
    'label': label,
    'value': notifier.weightText(day.weight!, showUnit: false),
    'spoken': notifier.weightText(day.weight!),
    if (day.state == TodayState.current)
      'detail': l10n.pacePerWeek(
        change: notifier.changeText(
          MeasurementInterpolation().slopeAtDay(day.today) *
              DateTime.daysPerWeek,
        ),
      ),
    if (day.state != TodayState.starting) 'chartEnd': isoDay(day.trendDay!),
  };
}

Map<String, Object> _chart(TraleNotifier notifier, List<TodaySummary> days) {
  final double scaling = notifier.unit.scaling;
  final DateTime last = days
      .lastWhere(
        (TodaySummary day) => day.state == TodayState.current,
        orElse: () => days.first,
      )
      .trendDay!;
  final TrendChartData data = TrendChartData.of(
    MeasurementInterpolation(),
    from: dayAfter(days.first.trendDay!, -_chartDays),
    end: last,
    unitInKg: scaling,
    minSpan: 0,
    showReadings: !notifier.trendOnly,
    showPlan: false,
  );
  double rounded(double weight) =>
      double.parse(weight.toStringAsFixed(_chartDecimals));
  return <String, Object>{
    'start': isoDay(data.start),
    'shownDays': _chartDays,
    'minSpan': ChartLayout.minSpanKg / scaling,
    'trend': data.trend.map(rounded).toList(),
    'readings': <List<num>>[
      for (final ChartPoint point in data.readings)
        <num>[point.day.round(), rounded(point.weight)],
    ],
  };
}

/// The colours of the widgets as JSON, those of the app in both modes.
String widgetLook(TraleNotifier notifier) => jsonEncode(<String, Object>{
  'mode': notifier.themeMode.name,
  'light': _colors(notifier.lightTheme.colorScheme),
  'dark': _colors(notifier.darkTheme.colorScheme),
});

Map<String, int> _colors(ColorScheme colors) => <String, int>{
  'background': colors.surface.toARGB32(),
  'raised': colors.surfaceContainerLow.toARGB32(),
  'text': colors.onSurface.toARGB32(),
  'secondary': colors.onSurfaceVariant.toARGB32(),
  'accent': colors.primary.toARGB32(),
  'onAccent': colors.onPrimary.toARGB32(),
  'tick': colors.outline.toARGB32(),
};
