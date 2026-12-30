import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPAppLogger;
import 'package:trale/core/app_system.dart';
import 'package:trale/core/app_texts.dart';
import 'package:trale/core/log_requests.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/reminder_plan.dart';
import 'package:trale/core/reply_handler.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/widget_content.dart';
import 'package:trale/widget/log/log_sheet.dart';

/// Keeps the widgets and the reminder as the diary and the settings are, and
/// stores what is typed in the reminder.
class SystemLink {
  /// Creates the link for the settings of [_notifier].
  SystemLink(this._notifier);

  final TraleNotifier _notifier;

  late final ReplyHandler _replies = ReplyHandler(
    _notifier,
    onStored: () => push(withLook: false),
  );

  Timer? _timer;

  /// What was handed over last, by what it is for.
  final Map<Object, String> _pushed = <Object, String>{};

  /// Collects changes that come together, such as those of an import.
  static const Duration _delay = Duration(milliseconds: 300);

  /// Works through what waits from before, and follows every change for as
  /// long as the app runs.
  Future<void> start() async {
    AppSystem().listen(onReplies: handleReplies, onOpenLog: _openLog);
    _notifier.addListener(schedule);
    MeasurementDatabase().streamController.stream.listen((_) => schedule());
    // The language, the clock or the day may be another one by now.
    AppLifecycleListener(onResume: schedule);
    await _openLog();
    await push();
    await handleReplies();
  }

  Future<void> _openLog() async {
    if (await AppSystem().takeLogRequest()) {
      LogRequests().request(LogSide.weight);
    }
  }

  /// Stores what was typed in the reminder.
  Future<void> handleReplies() => _replies.handleAll();

  /// Hands over what changed, soon.
  void schedule() {
    _timer?.cancel();
    _timer = Timer(_delay, push);
  }

  /// Hands over what changed since the last time.
  ///
  /// Only the app itself knows the colours of the phone, so without a screen
  /// the look stays [withLook] false.
  Future<void> push({bool withLook = true}) async {
    final AppSystem system = AppSystem();
    final DateTime today = DateTime.now();
    try {
      final AppTexts texts = await AppTexts.load(_notifier);
      if (withLook) {
        await _save(system.saveWidgetLook, widgetLook(_notifier));
      }
      await _save(
        system.saveReminder,
        reminderPlan(_notifier, texts, today: today),
      );
      await _save(
        system.saveWidgets,
        widgetContent(_notifier, texts, today: today),
      );
    } catch (e) {
      QPAppLogger.error('Failed to update', tag: 'SystemLink', error: e);
    }
  }

  Future<void> _save(
    Future<void> Function(String content) save,
    String content,
  ) async {
    if (_pushed[save] != content) {
      await save(content);
      _pushed[save] = content;
    }
  }
}
