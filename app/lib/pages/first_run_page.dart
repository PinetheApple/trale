import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/log_requests.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/home.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/first_run/goal_question.dart';
import 'package:trale/widget/first_run/reminder_question.dart';
import 'package:trale/widget/first_run/weight_question.dart';

/// The questions of the first run: weight, goal and reminder.
class FirstRunPage extends StatefulWidget {
  /// Creates the page.
  const FirstRunPage({super.key});

  @override
  State<FirstRunPage> createState() => _FirstRunPageState();
}

class _FirstRunPageState extends State<FirstRunPage> {
  static const int _count = 3;

  /// The question that shows, counted from one.
  int _step = 1;

  /// The first weight, which going back lets the user change.
  SortedMeasurement? _entry;

  void _next() {
    if (_step == _count) {
      _finish();
    } else {
      setState(() => _step++);
    }
  }

  void _back() => setState(() => _step--);

  void _finish() {
    Provider.of<TraleNotifier>(context, listen: false).isFirstRun = false;
    // The widget that asked for a first weight has got it.
    LogRequests().clear();
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute<void>(builder: (_) => const Home()));
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _step == 1,
    onPopInvokedWithResult: (bool didPop, _) {
      if (!didPop) {
        _back();
      }
    },
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyleOf(context),
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.maxContentWidth,
              ),
              child: Column(
                children: <Widget>[
                  _bar(context),
                  Expanded(child: _question()),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Goes on without a reminder to back up what just came from a backup.
  void _finishRestored() {
    Provider.of<TraleNotifier>(
      context,
      listen: false,
    ).latestBackupReminderDate = DateTime.now();
    _finish();
  }

  Widget _question() => switch (_step) {
    1 => WeightQuestion(
      entry: _entry,
      onSaved: (SortedMeasurement entry) {
        _entry = entry;
        _next();
      },
      onRestored: _finishRestored,
    ),
    2 => GoalQuestion(onAnswered: _next),
    _ => ReminderQuestion(onAnswered: _next),
  };

  Widget _bar(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.spaceSm,
        vertical: AppLayout.spaceXs,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _step == 1
                  ? const SizedBox(height: AppLayout.touchTarget)
                  : _button(l10n.goBack, _back),
            ),
          ),
          Text(
            l10n.firstRunStep(step: _step, count: _count),
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _step == 1 ? null : _button(l10n.skip, _next),
            ),
          ),
        ],
      ),
    );
  }

  /// Smaller rather than broken inside its only word where text is large.
  Widget _button(String label, VoidCallback onPressed) => FittedBox(
    fit: BoxFit.scaleDown,
    child: TextButton(onPressed: onPressed, child: Text(label)),
  );
}
