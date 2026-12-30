import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/backup_interval.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/first_day.dart';
import 'package:trale/core/interpolation.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/milestone_plan.dart';
import 'package:trale/core/palette.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/print_format.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/today_row.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/user_data.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/core/zoom_level.dart';
import 'package:trale/theme/app_colors.dart';
import 'package:trale/theme/app_theme.dart';

part 'trale_notifier/backup_state.dart';
part 'trale_notifier/reminder_state.dart';
part 'trale_notifier/stats_state.dart';
part 'trale_notifier/theme_state.dart';
part 'trale_notifier/user_state.dart';

/// App-level ChangeNotifier extending [QPNotifier] with trale-specific state.
class TraleNotifier extends QPNotifier {
  /// Creates the notifier, initialising [QPNotifier] with [Preferences].
  TraleNotifier() : super(Preferences());

  /// Typed access to trale's own [Preferences] subclass.
  Preferences get _prefs => prefs as Preferences;

  @override
  Color get seedColor => seedOf(palette);

  /// The colour the accents of [palette] are made from.
  Color seedOf(Palette palette) => switch (palette) {
    Palette.standard => appSeedColor,
    Palette.system => systemSeedColor,
    _ => palette.qpTheme!.seed,
  };

  /// The widgets have these colours too, so a change is told to all listeners.
  @override
  void setSystemColors(QPSystemColors? colors) {
    final bool isNew = !identical(colors, systemColors);
    super.setSystemColors(colors);
    if (isNew) {
      WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());
    }
  }

  /// Whether a recompute for a changed goal is already scheduled.
  bool _goalRecomputePending = false;

  /// Deletes all entries, settings and reminders; false, with everything still
  /// there, if the storage reports an error.
  Future<bool> deleteEverything() async {
    if (!await deleteAllEntries()) {
      return false;
    }
    final int buildNumber = lastBuildNumber;
    await factoryReset();
    // Still no new install, which has none and starts with the first run.
    lastBuildNumber = buildNumber;
    await QPReminderRegistry().cancelAll();
    return true;
  }
}
