import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/health_connect_messages.dart';
import 'package:trale/core/health_connect_service.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_message.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/settings/info_box.dart';

/// Settings of the exchange of weights with Health Connect.
class HealthConnectSettingsPage extends StatefulWidget {
  /// Creates the page.
  const HealthConnectSettingsPage({super.key});

  @override
  State<HealthConnectSettingsPage> createState() =>
      _HealthConnectSettingsPageState();
}

class _HealthConnectSettingsPageState extends State<HealthConnectSettingsPage>
    with WidgetsBindingObserver {
  /// Whether the phone has Health Connect, null until that is known.
  bool? _isAvailable;

  /// The access that was refused last, null if none was.
  ({bool read, bool write})? _refused;

  /// Whether weights are on their way.
  bool _isBusy = false;

  TraleNotifier get _notifier =>
      Provider.of<TraleNotifier>(context, listen: false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkAvailability();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // It may have been installed meanwhile.
      _checkAvailability();
    }
  }

  Future<void> _checkAvailability() async {
    final bool isAvailable = await HealthConnectService().isAvailable();
    if (mounted) {
      setState(() => _isAvailable = isAvailable);
    }
  }

  /// Asks for access unless there is some already; false if it is refused.
  Future<bool> _allow({required bool read, required bool write}) async {
    final HealthConnectService service = HealthConnectService();
    final bool isAllowed =
        await service.hasPermissions(read: read, write: write) ||
        await service.requestPermissions(read: read, write: write);
    if (mounted) {
      setState(() => _refused = isAllowed ? null : (read: read, write: write));
    }
    return isAllowed;
  }

  Future<void> _setEnabled({required bool value}) async {
    if (value) {
      if (await _allow(read: true, write: true)) {
        _notifier.healthConnectEnabled = true;
      }
      return;
    }
    _notifier
      ..healthConnectEnabled = false
      ..healthConnectImportEnabled = false
      ..healthConnectExportEnabled = false;
    setState(() => _refused = null);
    await HealthConnectService().revokePermissions();
  }

  Future<void> _setImport({required bool value}) async {
    if (value && !await _allow(read: true, write: false)) {
      return;
    }
    _notifier.healthConnectImportEnabled = value;
    if (value) {
      await _importAll();
    }
  }

  Future<void> _setExport({required bool value}) async {
    if (!value || await _allow(read: false, write: true)) {
      _notifier.healthConnectExportEnabled = value;
    }
  }

  /// Runs [task] with the actions off and says how it went.
  Future<void> _run(Future<String> Function(AppLocalizations l10n) task) async {
    setState(() => _isBusy = true);
    final String message = await task(context.l10n);
    if (mounted) {
      setState(() => _isBusy = false);
      showAppMessage(context, text: message);
    }
  }

  Future<void> _sync() => _run(
    (AppLocalizations l10n) async =>
        healthConnectSyncMessage(l10n, await HealthConnectService().sync()),
  );

  Future<void> _importAll() => _run(
    (AppLocalizations l10n) async => healthConnectImportMessage(
      l10n,
      await HealthConnectService().importMeasurements(
        ignoreOwnOrigin: true,
        requestHistory: true,
      ),
    ),
  );

  Future<void> _exportAll() => _run(
    (AppLocalizations l10n) async => l10n.healthConnectExportSuccess(
      count: await HealthConnectService().exportAllMeasurements(),
    ),
  );

  @override
  Widget build(BuildContext context) => AppPage(
    title: context.l10n.healthConnect,
    children: switch (_isAvailable) {
      null => const <Widget>[],
      false => _missing(context.l10n),
      true => _settings(context),
    },
  );

  List<Widget> _missing(AppLocalizations l10n) => <Widget>[
    InfoBox(
      icon: PhosphorIconsRegular.info,
      title: l10n.healthMissingTitle,
      text: l10n.healthMissingText,
    ),
    _button(l10n.getHealthConnect, HealthConnectService().install),
  ];

  Widget _button(String label, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppLayout.spaceLg,
      vertical: AppLayout.spaceSm,
    ),
    child: ElevatedButton(onPressed: onPressed, child: Text(label)),
  );

  List<Widget> _settings(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final bool isEnabled = notifier.healthConnectEnabled;
    return <Widget>[
      InfoBox(title: l10n.healthWarningTitle, text: l10n.healthWarningText),
      if (_refused case final ({bool read, bool write}) refused) ...<Widget>[
        InfoBox(
          icon: PhosphorIconsRegular.info,
          title: l10n.healthRefusedTitle,
          text: l10n.healthRefusedText,
          isError: true,
        ),
        _button(
          l10n.askAgain,
          () => _allow(read: refused.read, write: refused.write),
        ),
      ],
      RowGroup(
        children: <Widget>[
          SwitchRow(
            title: l10n.useHealthConnect,
            value: isEnabled,
            onChanged: (bool value) => _setEnabled(value: value),
          ),
          SwitchRow(
            title: l10n.bringWeightsIn,
            subtitle: l10n.bringWeightsInHint,
            value: isEnabled && notifier.healthConnectImportEnabled,
            onChanged: isEnabled && !_isBusy
                ? (bool value) => _setImport(value: value)
                : null,
          ),
          SwitchRow(
            title: l10n.sendWeightsOut,
            subtitle: l10n.sendWeightsOutHint,
            value: isEnabled && notifier.healthConnectExportEnabled,
            onChanged: isEnabled
                ? (bool value) => _setExport(value: value)
                : null,
          ),
        ],
      ),
      _actions(
        l10n,
        imports: isEnabled && notifier.healthConnectImportEnabled,
        exports: isEnabled && notifier.healthConnectExportEnabled,
      ),
      GroupNote(l10n.measurementsStayHere),
    ];
  }

  Widget _actions(
    AppLocalizations l10n, {
    required bool imports,
    required bool exports,
  }) {
    String? missing(String setting, {required bool isOn}) =>
        isOn ? null : l10n.turnOnFirst(setting: setting);
    return RowGroup(
      title: l10n.rightNow,
      children: <Widget>[
        AppListRow(
          icon: PhosphorIconsRegular.arrowsClockwise,
          title: l10n.syncNow,
          value: imports || exports ? _syncedAt(l10n) : null,
          enabled: !_isBusy && (imports || exports),
          onTap: _sync,
        ),
        AppListRow(
          icon: PhosphorIconsRegular.downloadSimple,
          title: l10n.importAllHistory,
          subtitle: missing(l10n.bringWeightsIn, isOn: imports),
          enabled: !_isBusy && imports,
          onTap: _importAll,
        ),
        AppListRow(
          icon: PhosphorIconsRegular.export,
          title: l10n.exportAllHistory,
          subtitle: missing(l10n.sendWeightsOut, isOn: exports),
          enabled: !_isBusy && exports,
          onTap: _exportAll,
        ),
      ],
    );
  }

  /// When weights last went in or out: minutes ago, a time today, or a day.
  String? _syncedAt(AppLocalizations l10n) {
    final DateTime? date = Preferences().healthConnectSyncedAt;
    if (date == null) {
      return null;
    }
    final DateTime now = DateTime.now();
    final Duration ago = now.difference(date);
    return ago < const Duration(hours: 1)
        ? l10n.minutesAgo(count: ago.inMinutes)
        : DateUtils.isSameDay(date, now)
        ? TimeOfDay.fromDateTime(date).format(context)
        : DateWords.of(context).day(date);
  }
}
