import 'package:quick_actions/quick_actions.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/widget/log/log_sheet.dart';

/// Opens the log sheet for the shortcuts of the launcher icon, the widgets and
/// the reminder.
///
/// What starts the app is kept until the home page is ready for it.
class LogRequests {
  /// Returns the singleton instance.
  factory LogRequests() => _instance;
  LogRequests._();
  static final LogRequests _instance = LogRequests._();

  final QuickActions _quickActions = const QuickActions();

  /// What each shortcut opens, by the name Android knows it by.
  static const Map<String, LogSide> _shortcuts = <String, LogSide>{
    'action_add_weight': LogSide.weight,
    'action_add_measurements': LogSide.measurements,
  };

  LogSide? _pending;
  void Function(LogSide side)? _handler;

  /// Starts to listen for the shortcuts; called once, on start-up.
  void init() {
    _quickActions.initialize((String type) {
      if (_shortcuts[type] case final LogSide side) {
        request(side);
      }
    });
  }

  /// Offers the shortcuts, in the language of [l10n].
  Future<void> setShortcuts(AppLocalizations l10n) =>
      _quickActions.setShortcutItems(<ShortcutItem>[
        for (final MapEntry<String, LogSide>(
              key: String type,
              value: LogSide side,
            )
            in _shortcuts.entries)
          switch (side) {
            LogSide.weight => ShortcutItem(
              type: type,
              localizedTitle: l10n.logWeight,
              icon: 'ic_shortcut_add',
            ),
            LogSide.measurements => ShortcutItem(
              type: type,
              localizedTitle: l10n.logMeasurements,
              icon: 'ic_shortcut_measure',
            ),
          },
      ]);

  /// Opens the log sheet with [side], now or once there is a handler.
  void request(LogSide side) {
    final void Function(LogSide side)? handler = _handler;
    if (handler == null) {
      _pending = side;
    } else {
      handler(side);
    }
  }

  /// Hands requests to [handler], the one that waits first.
  void registerHandler(void Function(LogSide side) handler) {
    _handler = handler;
    if (_pending case final LogSide side) {
      _pending = null;
      handler(side);
    }
  }

  /// Keeps requests again, as the home page is gone.
  void unregisterHandler() => _handler = null;

  /// Drops a request the first run has answered.
  void clear() => _pending = null;
}
