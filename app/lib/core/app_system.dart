import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:trale/core/reply.dart';

/// The native side of the app: the reminder to weigh in, the replies typed in
/// it and the widgets on the home screen.
class AppSystem {
  /// Returns the singleton instance.
  factory AppSystem() => _instance;

  AppSystem._();

  /// Constructor a fake calls through in tests.
  @visibleForTesting
  AppSystem.forTesting();

  static AppSystem _instance = AppSystem._();

  /// Replaces the singleton with a fake for testing.
  @visibleForTesting
  static set testInstance(AppSystem instance) => _instance = instance;

  /// Restores the real singleton after testing.
  @visibleForTesting
  static void resetInstance() => _instance = AppSystem._();

  final MethodChannel _channel = const MethodChannel('pinetrale/system');

  /// Calls [onReplies] when something was typed or tapped in the notification,
  /// and [onOpenLog] when the log sheet is asked for.
  void listen({
    required Future<void> Function() onReplies,
    required Future<void> Function() onOpenLog,
  }) => _channel.setMethodCallHandler(
    (MethodCall call) => switch (call.method) {
      'handleReplies' => onReplies(),
      'openLog' => onOpenLog(),
      _ => throw MissingPluginException(call.method),
    },
  );

  /// Completes once no engine without a screen has the diary open.
  ///
  /// The app has to wait for it before it opens anything that is stored.
  Future<void> waitForDiary() => _channel.invokeMethod<void>('waitForDiary');

  /// The replies still to be handled, the oldest first.
  Future<List<Reply>> replies() async {
    final String? replies = await _channel.invokeMethod<String>('replies');
    return <Reply>[
      for (final Object? reply in jsonDecode(replies!) as List<dynamic>)
        Reply.fromJson(reply! as Map<String, dynamic>),
    ];
  }

  /// Forgets the reply called [id].
  Future<void> removeReply(String id) =>
      _channel.invokeMethod<void>('removeReply', id);

  /// Gives the diary back and ends the engine without a screen; false if more
  /// replies came in, unless [isForced].
  Future<bool> finishReplies({bool isForced = false}) async =>
      (await _channel.invokeMethod<bool>('finishReplies', isForced))!;

  /// Shows [answer] in place of the reminder.
  Future<void> showAnswer(ReplyAnswer answer) =>
      _channel.invokeMethod<void>('showAnswer', jsonEncode(answer.toJson()));

  /// Takes the answer away.
  Future<void> clearAnswer() => _channel.invokeMethod<void>('clearAnswer');

  /// Shows the reminder again without a sound, unless today has an entry.
  Future<void> remindAgain() => _channel.invokeMethod<void>('remindAgain');

  /// Whether the log sheet was asked for since the last call.
  Future<bool> takeLogRequest() async =>
      (await _channel.invokeMethod<bool>('takeLogRequest'))!;

  /// Whether the phone shows times with 24 hours.
  Future<bool> is24Hour() async =>
      (await _channel.invokeMethod<bool>('is24Hour'))!;

  /// Hands over when to remind, and in which words.
  Future<void> saveReminder(String plan) =>
      _channel.invokeMethod<void>('saveReminder', plan);

  /// Hands over what the widgets show on the next days.
  Future<void> saveWidgets(String content) =>
      _channel.invokeMethod<void>('saveWidgets', content);

  /// Hands over the colours of the widgets.
  Future<void> saveWidgetLook(String look) =>
      _channel.invokeMethod<void>('saveWidgetLook', look);
}
