import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/goal_milestones.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/pages/goal_page.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/big_number.dart';
import 'package:trale/widget/goal/labelled_number.dart';
import 'package:trale/widget/goal/milestone_texts.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/ruler/horizontal_ruler.dart';
import 'package:trale/widget/weight_texts.dart';

/// Opens the page of [milestone], or that of the goal if it was the goal in
/// use.
Future<void> openReached(BuildContext context, Milestone milestone) => openPage(
  context,
  milestone.isGoal ? const GoalPage() : MilestonePage(milestone: milestone),
);

/// A milestone, how it was reached and which one is next.
class MilestonePage extends StatefulWidget {
  /// Creates the page of [milestone].
  const MilestonePage({required this.milestone, super.key});

  /// The milestone.
  final Milestone milestone;

  @override
  State<MilestonePage> createState() => _MilestonePageState();
}

class _MilestonePageState extends State<MilestonePage> {
  Milestone get _milestone => widget.milestone;

  late final StreamSubscription<List<Measurement>> _changes;

  @override
  void initState() {
    super.initState();
    _changes = MeasurementDatabase().streamController.stream.listen(
      (_) => _onChange(),
    );
  }

  @override
  void dispose() {
    _changes.cancel();
    super.dispose();
  }

  /// Leaves the page when undoing an entry takes the milestone back.
  void _onChange() {
    if (MilestoneDatabase().has(_milestone)) {
      setState(() {});
      return;
    }
    final ModalRoute<dynamic> route = ModalRoute.of(context)!;
    if (route.isCurrent) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).removeRoute(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final double scaling = notifier.unit.scaling;
    final bool isLosing = _milestone.weight < _milestone.startWeight;
    return AppPage(
      title: '',
      isClosed: true,
      children: <Widget>[
        LabelledNumber(
          label: _milestone.isGoal
              ? l10n.goalReachedTitle
              : l10n.milestoneReached,
          value: notifier.weightText(
            _milestone.weight,
            showUnit: false,
            trailingZeros: false,
          ),
          unit: notifier.unit.name,
          size: BigNumberSize.large,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppLayout.spaceLg,
            AppLayout.spaceSm,
            AppLayout.spaceLg,
            AppLayout.spaceMd,
          ),
          child: Text(
            notifier.milestoneSentence(l10n, DateWords.of(context), _milestone),
            style: Theme.of(context).textTheme.sentence,
          ),
        ),
        HorizontalRuler(
          value: _milestone.weight / scaling,
          grid: notifier.rulerGrid,
          semanticLabel: l10n.milestoneReached,
          formatValue: (double value) => notifier.markText(value * scaling),
        ),
        const SizedBox(height: AppLayout.spaceXl),
        RowGroup(children: _rows(l10n, notifier)),
        GroupNote(isLosing ? l10n.milestoneStaysUp : l10n.milestoneStaysDown),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppLayout.spaceLg,
            vertical: AppLayout.spaceSm,
          ),
          child: FilledButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(l10n.done),
          ),
        ),
      ],
    );
  }

  List<Widget> _rows(AppLocalizations l10n, TraleNotifier notifier) {
    final double? next = _next(notifier);
    return <Widget>[
      AppListRow(
        title: l10n.sinceYourStart,
        value: notifier.changeText(_milestone.weight - _milestone.startWeight),
      ),
      if (_sinceLast(l10n, notifier) case final String value)
        AppListRow(title: l10n.sinceLastMilestone, value: value),
      if (next != null)
        AppListRow(
          title: l10n.nextMark,
          value: next == notifier.effectiveTargetWeight
              ? l10n.weightIsGoal(weight: notifier.markText(next))
              : notifier.markText(next),
        ),
    ];
  }

  /// How far and how long the way from the milestone before was, null for the
  /// first one.
  String? _sinceLast(AppLocalizations l10n, TraleNotifier notifier) {
    final Milestone? last = MilestoneDatabase()
        .since(_milestone.startDay)
        .takeWhile((Milestone other) => other.weight != _milestone.weight)
        .lastOrNull;
    if (last == null) {
      return null;
    }
    final String weight = notifier.distanceText(
      _milestone.weight - last.weight,
    );
    final int days = daysBetween(last.day, _milestone.day);
    final int weeks = (days / DateTime.daysPerWeek).round();
    return weeks < _minWeeks
        ? l10n.weightInDays(weight: weight, count: days)
        : l10n.weightInWeeks(weight: weight, count: weeks);
  }

  /// Weeks from which a time is told in weeks.
  static const int _minWeeks = 2;

  /// The weight to reach next, null unless this is the last milestone of the
  /// goal in use.
  double? _next(TraleNotifier notifier) {
    final GoalMilestones? milestones = GoalMilestones.of(notifier);
    final Milestone? last = milestones?.reached.lastOrNull;
    return last?.weight == _milestone.weight &&
            daysBetween(last!.startDay, _milestone.startDay) == 0
        ? milestones!.ahead.firstOrNull
        : null;
  }
}
