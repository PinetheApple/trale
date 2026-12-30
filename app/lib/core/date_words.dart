import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/print_format.dart';
import 'package:trale/core/trale_notifier.dart';

/// Writes dates in words, with day and month in the order the user chose.
///
/// The year only shows where it is not the one of today.
class DateWords {
  /// Creates the words for [locale] and the chosen date [format].
  DateWords({
    required this.locale,
    required TraleDatePrintFormat format,
    required this.today,
  }) : _ownDayFirst = _ownOrder(locale, format);

  /// The words for the settings around [context].
  factory DateWords.of(BuildContext context, {bool listen = true}) => DateWords(
    locale: Localizations.localeOf(context).toString(),
    format: Provider.of<TraleNotifier>(context, listen: listen).datePrintFormat,
    today: DateTime.now(),
  );

  /// The locale the words are in.
  final String locale;

  /// The day the dates are seen from.
  final DateTime today;

  /// Whether the day comes first, null for the order of the locale.
  final bool? _ownDayFirst;

  static final RegExp _simpleDay = RegExp(r'^d\.? MMMM$');
  static final RegExp _simpleMonth = RegExp(r'^MMMM d$');

  static bool? _ownOrder(String locale, TraleDatePrintFormat format) {
    final bool? dayFirst = switch (format) {
      TraleDatePrintFormat.ddMMyyyy || TraleDatePrintFormat.ddMMyyyyDot => true,
      TraleDatePrintFormat.MMddyyyy => false,
      _ => null,
    };
    final String pattern = DateFormat.MMMMd(locale).pattern!;
    final bool localeDayFirst = pattern.indexOf('d') < pattern.indexOf('M');
    return dayFirst == localeDayFirst ? null : dayFirst;
  }

  DateFormat _format(DateFormat ofLocale, String dayFirst, String monthFirst) =>
      switch (_ownDayFirst) {
        true => DateFormat(dayFirst, locale),
        false => DateFormat(monthFirst, locale),
        null => ofLocale,
      };

  /// Day and month, such as '12 December'.
  String day(DateTime date) => date.year == today.year
      ? _dayFormat.format(date)
      : _format(
          DateFormat.yMMMMd(locale),
          'd MMMM y',
          'MMMM d, y',
        ).format(date);

  DateFormat get _dayFormat =>
      _format(DateFormat.MMMMd(locale), 'd MMMM', 'MMMM d');

  /// Weekday, day and month, such as 'Saturday 12 December'.
  String weekday(DateTime date) =>
      (date.year == today.year
              ? _format(
                  DateFormat.MMMMEEEEd(locale),
                  'EEEE d MMMM',
                  'EEEE, MMMM d',
                )
              : _format(
                  DateFormat.yMMMMEEEEd(locale),
                  'EEEE d MMMM y',
                  'EEEE, MMMM d, y',
                ))
          .format(date);

  /// Month and year, such as 'December 2026'.
  String month(DateTime date) => DateFormat.yMMMM(locale).format(date);

  /// Name of the month, such as 'August', with the year if it is another one.
  String fullMonth(DateTime date) =>
      (date.year == today.year
              ? DateFormat.MMMM(locale)
              : DateFormat.yMMMM(locale))
          .format(date);

  /// Day and month in short, such as '12 Dec'.
  String shortDay(DateTime date) =>
      (date.year == today.year
              ? _format(DateFormat.MMMd(locale), 'd MMM', 'MMM d')
              : _format(DateFormat.yMMMd(locale), 'd MMM y', 'MMM d, y'))
          .format(date);

  /// Name of a [weekday] as [DateTime] counts them, such as 'Saturday'.
  String weekdayName(int weekday) =>
      DateFormat.EEEE(locale).format(_dayOfWeek(weekday));

  /// Name of a [weekday] in short, such as 'Sat'.
  String shortWeekdayName(int weekday) => shortWeekday(_dayOfWeek(weekday));

  static DateTime _dayOfWeek(int weekday) =>
      DateTime(2024, DateTime.january, weekday);

  /// Weekday in short, such as 'Sat'.
  String shortWeekday(DateTime date) => DateFormat.E(locale).format(date);

  /// Month in short, such as 'Dec', with the year if it is another one.
  String shortMonth(DateTime date) =>
      (date.year == today.year
              ? DateFormat.MMM(locale)
              : DateFormat.yMMM(locale))
          .format(date);

  /// Month in short, such as 'Dec' or 'Dec 2026'.
  String monthName(DateTime date, {required bool withYear}) =>
      (withYear ? DateFormat.yMMM(locale) : DateFormat.MMM(locale)).format(
        date,
      );

  /// The two ends of a range of days, the month once if they share it.
  ({String from, String to}) range(DateTime from, DateTime to) {
    if (from.year == to.year && from.month == to.month) {
      final String pattern = _dayFormat.pattern!;
      if (_simpleDay.hasMatch(pattern)) {
        final DateFormat dayOnly = DateFormat(pattern.split(' ').first, locale);
        return (from: dayOnly.format(from), to: day(to));
      }
      if (_simpleMonth.hasMatch(pattern) && to.year == today.year) {
        return (from: day(from), to: '${to.day}');
      }
    }
    return (from: day(from), to: day(to));
  }
}

/// The day [days] after [day], or before it if negative.
DateTime dayAfter(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

/// Days from [from] to [to], ignoring the time of day.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
