import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';

import 'package:trale/core/goal_milestones.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/log_requests.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/reminder_texts.dart';
import 'package:trale/core/system_link.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/first_run_page.dart';
import 'package:trale/pages/home.dart';

/// Splash screen for trale.
///
/// Delegates all generic splash behaviour to [QPSplash] and injects
/// trale-specific initialisation (database + notification rescheduling).
class Splash extends StatelessWidget {
  /// constructor
  const Splash({super.key});

  @override
  Widget build(BuildContext context) {
    return QPSplash(onInit: () => _init(context), homeBuilder: _firstPage);
  }

  Widget _firstPage(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    if (notifier.isFirstRun && MeasurementDatabase().isEmpty) {
      return const FirstRunPage();
    }
    // Entries that came back with a backup of the phone answer the questions.
    notifier.isFirstRun = false;
    return const Home();
  }

  Future<void> _init(BuildContext context) async {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    await MeasurementDatabase().reinit();
    restorePendingMilestone();
    unawaited(SystemLink(notifier).start());
    if (context.mounted) {
      final AppLocalizations l10n = context.l10n;
      unawaited(applyReminders(l10n));
      unawaited(LogRequests().setShortcuts(l10n));
    }
  }
}
