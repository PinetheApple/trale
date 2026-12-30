import 'dart:async';

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/health_connect_service.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/log_requests.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/body_screen.dart';
import 'package:trale/pages/changelog_page.dart';
import 'package:trale/pages/diary_screen.dart';
import 'package:trale/pages/milestone_page.dart';
import 'package:trale/pages/settings_overview.dart';
import 'package:trale/pages/today_screen.dart';
import 'package:trale/pages/trends_screen.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_header.dart';
import 'package:trale/widget/app_message.dart';
import 'package:trale/widget/app_navigation.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/log/log_sheet.dart';
import 'package:trale/widget/settings/backup_actions.dart';

/// The pages of the navigation.
enum HomePage {
  /// How the weight is doing.
  today,

  /// All statistics.
  trends,

  /// Measurements of the body.
  body,

  /// All entries.
  diary,
}

/// The first screen: its pages, the navigation and the button to log.
class Home extends StatefulWidget {
  /// constructor
  const Home({super.key});

  @override
  State<Home> createState() => HomeState();
}

/// State of [Home], which can switch between its pages.
class HomeState extends State<Home> with WidgetsBindingObserver {
  // Keeps the diary as it is while it moves between a page and a pane.
  final GlobalKey<DiaryScreenState> _diaryKey = GlobalKey<DiaryScreenState>();

  // Keeps the chosen day when the window becomes wide.
  final GlobalKey _trendsKey = GlobalKey();

  HomePage _page = HomePage.today;

  /// The pages that were opened, as the others are not built.
  final Set<HomePage> _opened = <HomePage>{HomePage.today};
  DateTime _today = DateTime.now();
  bool _isSheetOpen = false;
  bool _isSearching = false;
  late final StreamSubscription<void> _changes;

  @override
  void initState() {
    super.initState();
    _changes = MeasurementDatabase().streamController.stream.listen(
      (_) => _showMilestone(),
    );
    WidgetsBinding.instance.addObserver(this);
    LogRequests().registerHandler(_onLogRequest);
    WidgetsBinding.instance.addPostFrameCallback((_) => _showNews());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Asks for a call when a sheet or page above closes.
    if (ModalRoute.isCurrentOf(context) ?? false) {
      _showMilestone();
    }
  }

  @override
  void dispose() {
    _changes.cancel();
    WidgetsBinding.instance.removeObserver(this);
    LogRequests().unregisterHandler();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      return;
    }
    // It may be another day by now.
    setState(() => _today = DateTime.now());
    if (Preferences().healthConnectEnabled &&
        Preferences().healthConnectImportEnabled) {
      HealthConnectService().importMeasurements(days: 30);
    }
  }

  void _onLogRequest(LogSide side) {
    // Defer to the next frame so the navigator is ready to host the sheet
    // (the handler may fire during initState on cold start).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isSheetOpen) {
        _log(side: side);
      }
    });
  }

  Future<void> _log({LogSide side = LogSide.weight}) async {
    _isSheetOpen = true;
    await showLogSheet(context, side: side);
    _isSheetOpen = false;
  }

  /// Shows the changelog after an update and the reminder to back up.
  void _showNews() {
    if (!mounted) {
      return;
    }
    if (Preferences().showChangelog) {
      Preferences().showChangelog = false;
      openPage(context, const ChangelogPage());
    }
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    if (notifier.showBackupReminder) {
      showAppMessage(
        context,
        text: context.l10n.backupReminder,
        actionLabel: context.l10n.backupReminderButton.inCaps,
        onAction: () => exportBackup(context),
      );
      notifier.latestBackupReminderDate = DateTime.now();
    }
  }

  /// Shows the page of a milestone just reached, once nothing else is open and
  /// nothing is typed.
  void _showMilestone() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final Milestone? milestone = MilestoneDatabase().pending;
    if (milestone == null ||
        !mounted ||
        _isSearching ||
        !ModalRoute.of(context)!.isCurrent) {
      return;
    }
    MilestoneDatabase().pending = null;
    openReached(context, milestone);
  });

  /// Opens [page].
  void open(HomePage page) => setState(() {
    _page = page;
    _opened.add(page);
  });

  /// Opens the diary at [day].
  void openDay(DateTime day) {
    open(HomePage.diary);
    // The diary may only be built with the next frame.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _diaryKey.currentState?.showDay(day),
    );
  }

  void _setSearching(bool isSearching) {
    setState(() => _isSearching = isSearching);
    if (!isSearching) {
      _showMilestone();
    }
  }

  void _onBack() {
    if (_isSearching) {
      _diaryKey.currentState!.closeSearch();
    } else {
      open(HomePage.today);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size window = MediaQuery.sizeOf(context);
    final QPWindowSize size = QPWindowSize.fromWidth(window.width);
    final bool hasRail = size.isAtLeast(QPWindowSize.medium);
    final bool hasPane = size.isAtLeast(QPWindowSize.expanded);
    final Widget pages = SafeArea(
      bottom: hasRail,
      child: IndexedStack(
        index: _page.index,
        sizing: StackFit.expand,
        children: <Widget>[
          for (final HomePage page in HomePage.values)
            TickerMode(
              enabled: page == _page,
              child: _opened.contains(page)
                  ? _content(page, hasPane: hasPane)
                  : const SizedBox.shrink(),
            ),
        ],
      ),
    );
    return PopScope(
      canPop: _page == HomePage.today && !_isSearching,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop) {
          _onBack();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyleOf(context),
        child: Scaffold(
          bottomNavigationBar: hasRail ? null : _bar(context),
          body: hasRail
              ? Row(
                  children: <Widget>[
                    _rail(context),
                    Expanded(child: pages),
                  ],
                )
              : pages,
        ),
      ),
    );
  }

  Widget _content(HomePage page, {required bool hasPane}) => switch (page) {
    HomePage.today => hasPane ? _todayWithDiary() : _column(_todayScreen()),
    HomePage.trends =>
      hasPane ? _trends(hasPane: true) : _column(_trends(hasPane: false)),
    HomePage.body => _column(BodyScreen(profileButton: _profileButton())),
    // On Today, the pane has it.
    HomePage.diary =>
      hasPane && _page == HomePage.today
          ? const SizedBox.shrink()
          : _column(_diary()),
  };

  /// [child] no wider than lines read well.
  Widget _column(Widget child) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
      child: child,
    ),
  );

  Widget _todayWithDiary() => Row(
    children: <Widget>[
      Expanded(
        flex: AppLayout.paneFlex.main,
        child: _todayScreen(hasProfile: false),
      ),
      const VerticalDivider(),
      Expanded(
        flex: AppLayout.paneFlex.side,
        child: _page == HomePage.today
            ? _diary(isPane: true)
            : const SizedBox.shrink(),
      ),
    ],
  );

  Widget _todayScreen({bool hasProfile = true}) => TodayScreen(
    today: _today,
    onOpenDay: openDay,
    onOpenTrends: () => open(HomePage.trends),
    onOpenBody: () => open(HomePage.body),
    profileButton: hasProfile ? _profileButton() : null,
  );

  Widget _trends({required bool hasPane}) => TrendsScreen(
    key: _trendsKey,
    today: _today,
    onOpenDay: openDay,
    hasPane: hasPane,
    profileButton: _profileButton(),
  );

  Widget _diary({bool isPane = false}) => DiaryScreen(
    key: _diaryKey,
    isPane: isPane,
    profileButton: _profileButton(),
    onSearching: _setSearching,
  );

  Widget _profileButton() => ProfileButton(
    name: Provider.of<TraleNotifier>(context).userName,
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsOverviewPage()),
    ),
  );

  List<AppDestination> _destinations(BuildContext context) => <AppDestination>[
    AppDestination(
      icon: PhosphorIconsRegular.sunHorizon,
      selectedIcon: PhosphorIconsFill.sunHorizon,
      label: context.l10n.navToday,
    ),
    AppDestination(
      icon: PhosphorIconsRegular.chartLine,
      selectedIcon: PhosphorIconsFill.chartLine,
      label: context.l10n.navTrends,
    ),
    AppDestination(
      icon: PhosphorIconsRegular.ruler,
      selectedIcon: PhosphorIconsFill.ruler,
      label: context.l10n.navBody,
    ),
    AppDestination(
      icon: PhosphorIconsRegular.notebook,
      selectedIcon: PhosphorIconsFill.notebook,
      label: context.l10n.navDiary,
    ),
  ];

  Widget _bar(BuildContext context) => AppNavigationBar(
    destinations: _destinations(context),
    selectedIndex: _page.index,
    onSelected: (int index) => open(HomePage.values[index]),
    logLabel: context.l10n.logAction,
    onLog: _log,
  );

  Widget _rail(BuildContext context) => AppNavigationRail(
    destinations: _destinations(context),
    selectedIndex: _page.index,
    onSelected: (int index) => open(HomePage.values[index]),
    logLabel: context.l10n.logAction,
    onLog: _log,
  );
}
