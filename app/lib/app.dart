import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
// Not exported, as QPApp is its only user in the package.
// ignore: implementation_imports
import 'package:quantumphysique/src/app/qp_system_color_builder.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';

/// Root widget of the app.
///
/// Takes the place of [QPApp], which always builds quantumphysique's theme:
/// its getters are extension members and cannot be overridden.
class TraleApp extends StatefulWidget {
  /// Creates the app.
  const TraleApp({
    required this.notifier,
    required this.notificationIcon,
    required this.onInit,
    required this.home,
    required this.onGenerateRoute,
    super.key,
  });

  /// State of the app.
  final TraleNotifier notifier;

  /// Android drawable shown in the notification tray.
  final String notificationIcon;

  /// Runs once the preferences are loaded, before the first screen.
  final Future<void> Function() onInit;

  /// The first screen.
  final Widget home;

  /// Builds the routes reminders open.
  final RouteFactory onGenerateRoute;

  @override
  State<TraleApp> createState() => _TraleAppState();
}

class _TraleAppState extends State<TraleApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    qpPendingReminderRoute.addListener(_openPendingRoute);
    _init();
  }

  @override
  void dispose() {
    qpPendingReminderRoute.removeListener(_openPendingRoute);
    super.dispose();
  }

  Future<void> _init() async {
    await widget.notifier.prefs.loaded;
    // Before anything schedules a reminder.
    QPReminderRegistry().attach(widget.notifier.prefs);
    await _initNotifications();
    await widget.onInit();
    await _checkBuildNumber();
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  Future<void> _initNotifications() async {
    try {
      await QPNotificationService().init(
        androidIconName: widget.notificationIcon,
      );
    } catch (e) {
      QPAppLogger.error(
        'QPNotificationService init failed',
        tag: 'TraleApp',
        error: e,
      );
    }
  }

  /// Shows the first run on a new install, and the changelog on the first
  /// start after an update.
  Future<void> _checkBuildNumber() async {
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      final int buildNumber = int.parse(info.buildNumber);
      final int last = widget.notifier.lastBuildNumber;
      if (last == widget.notifier.prefs.defaultLastBuildNumber) {
        widget.notifier.isFirstRun = true;
      } else if (buildNumber > last) {
        widget.notifier.showChangelog = true;
      }
      if (buildNumber > last) {
        widget.notifier.lastBuildNumber = buildNumber;
      }
    } catch (e) {
      QPAppLogger.warning(
        'Could not read the build number',
        tag: 'TraleApp',
        error: e,
      );
    }
  }

  /// Opens the route of a reminder tapped while the app was running.
  ///
  /// One from a cold start arrives before the app is ready and is left to
  /// [QPSplash], as the first screen would pop it with itself.
  void _openPendingRoute() {
    if (!_ready || qpPendingReminderRoute.value == null) {
      return;
    }
    final QPReminderRoute route = takePendingReminderRoute()!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigatorKey.currentState?.pushNamed(
        route.name,
        arguments: route.arguments,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const SizedBox.shrink();
    }
    // Under both types, as the pages of quantumphysique look for its own.
    return MultiProvider(
      providers: <ChangeNotifierProvider<ChangeNotifier>>[
        ChangeNotifierProvider<TraleNotifier>.value(value: widget.notifier),
        ChangeNotifierProvider<QPNotifier>.value(value: widget.notifier),
      ],
      child: Consumer<TraleNotifier>(
        builder: (_, TraleNotifier notifier, _) => QPSystemColorBuilder(
          builder: (QPSystemColors? systemColors) {
            notifier.setSystemColors(systemColors);
            return _materialApp(notifier);
          },
        ),
      ),
    );
  }

  Widget _materialApp(TraleNotifier notifier) => MaterialApp(
    navigatorKey: _navigatorKey,
    theme: notifier.lightTheme,
    darkTheme: notifier.darkTheme,
    themeMode: notifier.themeMode,
    locale: notifier.locale,
    // AppLocalizations.localizationsDelegates is generated against
    // flutter_localizations, whose delegates provide the legacy
    // MaterialLocalizations type. material_ui's MaterialApp needs its own,
    // so pair the generated app delegate with material_ui's delegates.
    localizationsDelegates: <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      // Only the first delegate of a type loads, so it goes before the global.
      QPFirstDayLocalizationsDelegate(firstDay: notifier.firstDay),
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    routes: <String, WidgetBuilder>{'/': (_) => widget.home},
    onGenerateRoute: widget.onGenerateRoute,
    onGenerateTitle: (BuildContext context) => context.l10n.trale,
  );
}
