import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';
import 'package:trale/widget/ruler/vertical_ruler_layout.dart';
import 'package:trale/widget/weight_texts.dart';

/// A weight in kg on the way to the goal.
typedef GoalMark = ({
  double weight,

  /// What the weight is.
  String label,

  /// What there is to say about it.
  String note,

  /// Whether the trend has been there.
  bool isReached,
});

/// The way from the start to the goal, with the trend in between.
class GoalRuler extends StatelessWidget {
  /// Creates the ruler through [marks], of which the first is the start.
  const GoalRuler({required this.marks, required this.trend, super.key});

  /// The weights to mark, from the start to the goal.
  final List<GoalMark> marks;

  /// The trend in kg.
  final double trend;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final ThemeData theme = Theme.of(context);
    final RulerStyle style = RulerStyle.of(
      context,
      label: theme.textTheme.rulerPointer,
    );
    final double line = style.lineHeight(theme.textTheme.titleMedium!);
    final _GoalScale scale = _GoalScale(
      weights: <double>[
        trend / notifier.unit.scaling,
        for (final GoalMark mark in marks) mark.weight / notifier.unit.scaling,
      ],
      height: max(GoalLayout.height, line * (marks.length + 2) * 2),
      // The label of the trend is above its line.
      inset: 2 * line,
    );
    final double pointer = scale.yOf(trend / notifier.unit.scaling);
    final List<double?> places = placeRulerNotes(
      pointer: pointer - line / 2,
      notes: <double>[
        for (final GoalMark mark in marks)
          scale.yOf(mark.weight / notifier.unit.scaling),
      ],
      pointerHeight: line + 2 * AppLayout.spaceSm,
      noteHeight: line,
      height: scale.height,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
      child: SizedBox(
        height: scale.height,
        child: CustomPaint(
          painter: _GoalRulerPainter(
            scale: scale,
            style: style,
            start: marks.first.weight / notifier.unit.scaling,
            trend: trend / notifier.unit.scaling,
            ticksPerStep: notifier.rulerGrid.ticksPerStep,
          ),
          child: Stack(
            children: <Widget>[
              for (final (int index, double? y) in places.indexed)
                if (y != null) _at(y - line / 2, _mark(context, marks[index])),
              _at(pointer - line - AppLayout.spaceXs, _trend(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _at(double top, Widget child) => PositionedDirectional(
    top: top,
    start: GoalLayout.markInset,
    end: 0,
    child: child,
  );

  Widget _trend(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(
      start: GoalLayout.markSize + AppLayout.spaceSm,
    ),
    child: Text(
      context.l10n.trendAt(
        weight: Provider.of<TraleNotifier>(
          context,
        ).weightText(trend, showUnit: false),
      ),
      style: Theme.of(context).textTheme.rulerPointer.copyWith(
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );

  Widget _mark(BuildContext context, GoalMark mark) {
    final ThemeData theme = Theme.of(context);
    return MergeSemantics(
      child: Row(
        spacing: AppLayout.spaceSm,
        children: <Widget>[
          Icon(
            mark.isReached
                ? PhosphorIconsFill.checkCircle
                : PhosphorIconsRegular.circle,
            size: GoalLayout.markSize,
            // Phosphor would mirror the check for right-to-left text.
            textDirection: TextDirection.ltr,
            color: mark.isReached
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
          ),
          Text(mark.label, style: theme.textTheme.titleMedium),
          Expanded(
            child: Text(
              mark.note,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the weights are, in the unit of the user, the heaviest at the top.
@immutable
class _GoalScale {
  _GoalScale({
    required List<double> weights,
    required this.height,
    required this.inset,
  }) : _top = weights.reduce(max),
       _bottom = weights.reduce(min);

  final double height;

  /// Room above and below the weights.
  final double inset;
  final double _top;
  final double _bottom;

  double get unitExtent => (height - 2 * inset) / max(_top - _bottom, 1);

  double yOf(double weight) => inset + (_top - weight) * unitExtent;

  double weightAt(double y) => _top - (y - inset) / unitExtent;

  @override
  bool operator ==(Object other) =>
      other is _GoalScale &&
      other.height == height &&
      other.inset == inset &&
      other._top == _top &&
      other._bottom == _bottom;

  @override
  int get hashCode => Object.hash(height, inset, _top, _bottom);
}

class _GoalRulerPainter extends CustomPainter {
  const _GoalRulerPainter({
    required this.scale,
    required this.style,
    required this.start,
    required this.trend,
    required this.ticksPerStep,
  });

  final _GoalScale scale;
  final RulerStyle style;
  final double start;
  final double trend;
  final int ticksPerStep;

  @override
  void paint(Canvas canvas, Size size) {
    if (style.isRtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final RulerScale ticks = RulerScale.fitting(
      unitExtent: scale.unitExtent,
      ticksPerStep: ticksPerStep,
      minSpacing: 2 * RulerLayout.verticalMinTickSpacing,
    );
    for (final int mark in rulerMarks(
      min: max(0, scale.weightAt(size.height)),
      max: scale.weightAt(0),
      step: ticks.minor,
    )) {
      final double y = scale.yOf(mark / RulerScale.hundredths);
      canvas.drawLine(
        Offset(0, y),
        Offset(
          mark % ticks.medium == 0
              ? GoalLayout.tickLengths.major
              : GoalLayout.tickLengths.minor,
          y,
        ),
        RulerStyle.tickPaint(style.tick),
      );
    }
    final double y = scale.yOf(trend);
    canvas
      ..drawLine(
        Offset(0, scale.yOf(start)),
        Offset(0, y),
        RulerStyle.tickPaint(style.pointer, width: GoalLayout.barWidth),
      )
      ..drawLine(
        Offset(-GoalLayout.lineOverhang, y),
        Offset(size.width, y),
        style.pointerPaint,
      );
  }

  @override
  bool shouldRepaint(_GoalRulerPainter oldDelegate) =>
      oldDelegate.scale != scale ||
      oldDelegate.style != style ||
      oldDelegate.start != start ||
      oldDelegate.trend != trend ||
      oldDelegate.ticksPerStep != ticksPerStep;
}
