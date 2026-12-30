/// Days without a time, as they are stored: no time zone can move them.
library;

const int _yearDigits = 4;
const int _digits = 2;

/// The day [day] is in, for a box: as UTC, which reads the same everywhere.
DateTime storedDay(DateTime day) => DateTime.utc(day.year, day.month, day.day);

/// The start of the day [stored] holds, in the time zone of the phone.
DateTime localDay(DateTime stored) =>
    DateTime(stored.year, stored.month, stored.day);

/// [day] as text, such as '2026-12-12'.
String isoDay(DateTime day) => <String>[
  '${day.year}'.padLeft(_yearDigits, '0'),
  '${day.month}'.padLeft(_digits, '0'),
  '${day.day}'.padLeft(_digits, '0'),
].join('-');

/// The day [text] is written by [isoDay], null for anything else.
DateTime? parseIsoDay(String text) {
  final DateTime? day = DateTime.tryParse(text);
  return day != null && isoDay(day) == text ? localDay(day) : null;
}
