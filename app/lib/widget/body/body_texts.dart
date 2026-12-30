import 'package:quantumphysique/quantumphysique.dart' show QPCapExtension;
import 'package:trale/core/bidi.dart';
import 'package:trale/core/body_history.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';

/// Names a part of the body.
extension BodyPartName on BodyPart {
  /// Its name, such as 'Waist'.
  String title(AppLocalizations l10n) => l10n.bodyPart(part: name);
}

/// Writes measurements in the unit of the user.
extension BodyTexts on TraleNotifier {
  /// The unit of [part].
  BodyUnit bodyUnit(BodyPart part) => part.unit(heightUnit);

  /// A value without its unit, such as '88.5'.
  String bodyNumber(BodyPart part, double value) =>
      isolated(bodyUnit(part).format(value));

  /// A value, such as '88.5 cm'.
  String bodyValue(BodyPart part, double value) =>
      isolated(_withUnit(part, bodyUnit(part).format(value)));

  /// The value everything possible is below, such as '100%'.
  String bodyLimit(BodyPart part) => isolated(
    _withUnit(part, '${(part.limit / bodyUnit(part).stored).floor()}'),
  );

  /// A change with its sign, such as '\u22121.5 cm'.
  String bodyChange(BodyPart part, double change, {bool showUnit = true}) {
    final String size = bodyUnit(part).format(change);
    final String sign = double.parse(size) == 0
        ? ''
        : change < 0
        ? '\u2212'
        : '+';
    return isolated('$sign${showUnit ? _withUnit(part, size) : size}');
  }

  String _withUnit(BodyPart part, String number) {
    final BodyUnit unit = bodyUnit(part);
    return unit == BodyUnit.percent
        ? '$number${unit.symbol}'
        : '$number ${unit.symbol}';
  }

  /// How a measurement changed lately, such as '\u22121.5 in a month'.
  String recentBodyChange(
    AppLocalizations l10n,
    DateWords words,
    BodyPart part,
    BodyChange? recent,
  ) {
    if (recent == null) {
      return l10n.firstEntry;
    }
    if (double.parse(bodyUnit(part).format(recent.change)) == 0) {
      return l10n.noChange;
    }
    final String change = bodyChange(part, recent.change, showUnit: false);
    return switch (recent.since) {
      final DateTime day => l10n.changeSince(
        change: change,
        day: words.day(day),
      ),
      null => l10n.changeInMonth(change: change),
    };
  }

  /// All of [records], such as 'Waist 88.5 cm, hips 101.0 cm'.
  String bodyList(AppLocalizations l10n, List<BodyMeasurement> records) =>
      records
          .map((BodyMeasurement record) => bodyInline(l10n, record))
          .join(', ')
          .inCaps;

  /// A measurement within a sentence, such as 'waist 88.5 cm'.
  String bodyInline(AppLocalizations l10n, BodyMeasurement record) =>
      l10n.bodyPartValue(
        part: record.part.name,
        value: bodyValue(record.part, record.value),
      );
}
