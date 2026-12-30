import 'dart:ui' show PlatformDispatcher;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trale/core/app_system.dart';
import 'package:trale/core/bidi.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';

/// The texts of the app for notifications and widgets, which have no context
/// to find them with.
class AppTexts {
  /// Creates the texts.
  const AppTexts({
    required this.l10n,
    required this.words,
    required this.is24Hour,
  });

  /// The texts in the language, and with the formats, of the app.
  static Future<AppTexts> load(TraleNotifier notifier) async {
    final Locale locale = basicLocaleListResolution(<Locale>[
      ?notifier.locale,
      ...PlatformDispatcher.instance.locales,
    ], AppLocalizations.supportedLocales);
    return AppTexts(
      l10n: lookupAppLocalizations(locale),
      words: DateWords(
        locale: locale.toString(),
        format: notifier.datePrintFormat,
        today: DateTime.now(),
      ),
      is24Hour: await AppSystem().is24Hour(),
    );
  }

  /// The texts of the app.
  final AppLocalizations l10n;

  /// Writes dates.
  final DateWords words;

  /// Whether the phone shows times with 24 hours.
  final bool is24Hour;

  /// The time of [date], such as '7:00 AM'.
  String time(DateTime date) => isolated(
    DateFormat(is24Hour ? 'HH:mm' : 'h:mm a', words.locale).format(date),
  );
}
