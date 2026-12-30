import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart'
    show QPWindowSize, QPWindowSizeExtension;
import 'package:trale/core/constants.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/about.dart';
import 'package:trale/pages/faq.dart';
import 'package:trale/pages/goal_page.dart';
import 'package:trale/pages/settings_appearance.dart';
import 'package:trale/pages/settings_backup.dart';
import 'package:trale/pages/settings_health_connect.dart';
import 'package:trale/pages/settings_language.dart';
import 'package:trale/pages/settings_profile.dart';
import 'package:trale/pages/settings_reminder.dart';
import 'package:trale/pages/settings_today.dart';
import 'package:trale/pages/settings_trend.dart';
import 'package:trale/pages/settings_units.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/open_link.dart';
import 'package:trale/widget/settings/setting_values.dart';

/// The pages of the settings.
enum SettingsSection {
  /// Name and height.
  profile(PhosphorIconsRegular.user),

  /// The goal.
  goal(PhosphorIconsRegular.flag),

  /// Reminders to log.
  reminders(PhosphorIconsRegular.bell),

  /// Smoothing and charts.
  trend(PhosphorIconsRegular.chartLine),

  /// Rows of Today.
  today(PhosphorIconsRegular.layout),

  /// Units and dates.
  units(PhosphorIconsRegular.ruler),

  /// Colours.
  appearance(PhosphorIconsRegular.palette),

  /// Language.
  language(PhosphorIconsRegular.globe),

  /// Backup and import.
  backup(PhosphorIconsRegular.database),

  /// Health Connect.
  healthConnect(PhosphorIconsRegular.heartbeat),

  /// Questions and answers.
  faq(PhosphorIconsRegular.question),

  /// About the app.
  about(PhosphorIconsRegular.info);

  const SettingsSection(this.icon);

  /// Icon of the section.
  final IconData icon;

  /// Title of the section.
  String title(AppLocalizations l10n) => switch (this) {
    profile => l10n.profile,
    goal => l10n.goal,
    reminders => l10n.reminders,
    trend => l10n.trendAndChart,
    today => l10n.todayScreen,
    units => l10n.unitsAndDatesTitle,
    appearance => l10n.appearance,
    language => l10n.language,
    backup => l10n.backupAndImport,
    healthConnect => l10n.healthConnect,
    faq => l10n.questionsAndAnswers,
    about => l10n.aboutApp,
  };

  /// The page of the section.
  Widget page(BuildContext context) => switch (this) {
    profile => const ProfileSettingsPage(),
    goal => goalEntryPage(context),
    reminders => const ReminderSettingsPage(),
    trend => const TrendSettingsPage(),
    today => const TodaySettingsPage(),
    units => const UnitsSettingsPage(),
    appearance => const AppearanceSettingsPage(),
    language => const LanguageSettingsPage(),
    backup => const BackupSettingsPage(),
    healthConnect => const HealthConnectSettingsPage(),
    faq => const FaqPage(),
    about => const AboutPage(),
  };
}

/// The list of all settings with their values, beside the open page in a wide
/// window.
class SettingsOverviewPage extends StatefulWidget {
  /// Creates the page, with [initialSection] open in a wide window.
  const SettingsOverviewPage({
    this.initialSection = SettingsSection.profile,
    super.key,
  });

  /// The section a wide window starts with.
  final SettingsSection initialSection;

  @override
  State<SettingsOverviewPage> createState() => _SettingsOverviewPageState();
}

class _SettingsOverviewPageState extends State<SettingsOverviewPage> {
  /// The section the user opened last, null before the first.
  SettingsSection? _opened;

  /// A new navigator per section, so that back first leaves the pages opened
  /// from it.
  GlobalKey<NavigatorState> _paneKey = GlobalKey<NavigatorState>();

  /// The page over the list while the window has no room for both.
  Route<void>? _route;

  /// Whether the last build had two panes, null before the first.
  bool? _hadPanes;

  SettingsSection get _shown => _opened ?? widget.initialSection;

  void _open(SettingsSection section, {required bool hasPanes}) {
    if (section != _shown) {
      _paneKey = GlobalKey<NavigatorState>();
    }
    setState(() => _opened = section);
    if (!hasPanes) {
      _push(section);
    }
  }

  void _push(SettingsSection section) {
    final Route<void> route = MaterialPageRoute<void>(builder: section.page);
    _route = route;
    Navigator.of(context).push<void>(route).whenComplete(() {
      if (_route == route) {
        _route = null;
      }
    });
  }

  /// Keeps the open page in view when the window gains or loses a pane.
  void _onPanesChanged({required bool hasPanes}) {
    if (!mounted) {
      return;
    }
    if (!hasPanes) {
      if (_opened case final SettingsSection section when _route == null) {
        _push(section);
      }
      // Not under a sheet or a page it opened, which would lose their state.
    } else if (_route?.isCurrent ?? false) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasPanes = QPWindowSize.of(
      context,
    ).isAtLeast(QPWindowSize.expanded);
    if (_hadPanes != null && _hadPanes != hasPanes) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onPanesChanged(hasPanes: hasPanes),
      );
    }
    _hadPanes = hasPanes;
    final Widget list = _list(context, hasPanes: hasPanes);
    if (!hasPanes) {
      return list;
    }
    return Row(
      children: <Widget>[
        SizedBox(width: AppLayout.settingsListWidth, child: list),
        const VerticalDivider(),
        Expanded(child: _pane()),
      ],
    );
  }

  Widget _pane() => NavigatorPopHandler<void>(
    onPopWithResult: (_) => _paneKey.currentState?.maybePop(),
    child: Navigator(
      key: _paneKey,
      onGenerateRoute: (RouteSettings settings) =>
          MaterialPageRoute<void>(builder: _shown.page, settings: settings),
    ),
  );

  Widget _list(BuildContext context, {required bool hasPanes}) {
    final AppLocalizations l10n = context.l10n;
    Widget group(String title, List<SettingsSection> sections) => RowGroup(
      title: title,
      children: <Widget>[
        for (final SettingsSection section in sections)
          _row(context, section, hasPanes: hasPanes),
      ],
    );
    return AppPage(
      title: l10n.settings,
      children: <Widget>[
        group(l10n.settingsYou, const <SettingsSection>[
          SettingsSection.profile,
          SettingsSection.goal,
        ]),
        group(l10n.settingsApp, const <SettingsSection>[
          SettingsSection.reminders,
          SettingsSection.trend,
          SettingsSection.today,
          SettingsSection.units,
          SettingsSection.appearance,
          SettingsSection.language,
        ]),
        group(l10n.settingsData, const <SettingsSection>[
          SettingsSection.backup,
          SettingsSection.healthConnect,
        ]),
        group(l10n.settingsAbout, const <SettingsSection>[
          SettingsSection.faq,
          SettingsSection.about,
        ]),
        const Divider(indent: AppLayout.spaceLg, endIndent: AppLayout.spaceLg),
        AppListRow(
          icon: PhosphorIconsRegular.handHeart,
          title: l10n.supportTrale,
          subtitle: l10n.supportTraleHint,
          onTap: () => openLink(context, donationUrl),
          showChevron: true,
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    SettingsSection section, {
    required bool hasPanes,
  }) => AppListRow(
    icon: section.icon,
    title: section.title(context.l10n),
    value: SettingValues(
      l10n: context.l10n,
      notifier: Provider.of<TraleNotifier>(context),
      context: context,
    ).of(section),
    isSelected: hasPanes && section == _shown,
    onTap: () => _open(section, hasPanes: hasPanes),
    showChevron: true,
  );
}
