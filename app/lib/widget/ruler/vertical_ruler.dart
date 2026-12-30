import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';
import 'package:trale/widget/ruler/vertical_ruler_layout.dart';

/// The ruler at the end of a chart, its axis and legend in one.
///
/// It takes the height it is given and sizes its width to its labels. The
/// values from [min] to [max] cover the height without [plotPadding], which
/// has to match the chart beside it.
class VerticalRuler extends StatelessWidget {
  /// Creates a ruler from [min] to [max].
  const VerticalRuler({
    required this.min,
    required this.max,
    required this.trend,
    required this.grid,
    required this.semanticLabel,
    this.scale,
    this.plan,
    this.plotPadding = EdgeInsets.zero,
    super.key,
  }) : assert(min < max, 'The ruler needs a length');

  /// Value at the bottom.
  final double min;

  /// Value at the top.
  final double max;

  /// The trend, which the pointer is at.
  final double trend;

  /// The values of the ticks and the decimals of the trend.
  final RulerGrid grid;

  /// The trend, the reading and the plan, for screen readers.
  final String semanticLabel;

  /// The latest scale reading, if it is shown.
  final double? scale;

  /// The weight planned for today, if there is a plan.
  final double? plan;

  /// Space above and below the values.
  final EdgeInsets plotPadding;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final _VerticalRulerPainter painter = _VerticalRulerPainter(
      ruler: this,
      style: RulerStyle.of(
        context,
        label: theme.textTheme.rulerPointer.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
      background: theme.colorScheme.surfaceContainerLow,
      scaleLabel: context.l10n.rulerScale,
      planLabel: context.l10n.rulerPlan,
    );
    return Semantics(
      label: semanticLabel,
      image: true,
      child: CustomPaint(
        size: Size(painter.width, double.infinity),
        painter: painter,
      ),
    );
  }
}

class _VerticalRulerPainter extends CustomPainter {
  _VerticalRulerPainter({
    required this.ruler,
    required this.style,
    required this.background,
    required this.scaleLabel,
    required this.planLabel,
  });

  final VerticalRuler ruler;
  final RulerStyle style;
  final Color background;
  final String scaleLabel;
  final String planLabel;

  String get _trendLabel => ruler.grid.format(ruler.trend);

  Map<String, double> get _notes => <String, double>{
    scaleLabel: ?ruler.scale,
    planLabel: ?ruler.plan,
  };

  /// Width of the ruler with room for its labels.
  double get width {
    double widest = _widthOf(_trendLabel, style.label);
    for (final String note in _notes.keys) {
      widest = max(widest, _widthOf(note, style.note));
    }
    return max(
      RulerLayout.verticalWidth,
      RulerLayout.verticalLabelInset + widest + AppLayout.spaceSm,
    );
  }

  double _widthOf(String text, TextStyle textStyle) {
    final TextPainter painter = style.layOut(text, textStyle);
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  double _yOf(double value, Size size) {
    final Rect plot = ruler.plotPadding.deflateRect(Offset.zero & size);
    return plot.top +
        (ruler.max - value) / (ruler.max - ruler.min) * plot.height;
  }

  /// Distance [x] from the chart, on the side the text direction puts it.
  double _x(double x, Size size) => style.isRtl ? size.width - x : x;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = background);
    _paintTicks(canvas, size);

    final double pointer = _yOf(ruler.trend, size);
    canvas.drawLine(
      Offset(_x(0, size), pointer),
      Offset(_x(RulerLayout.verticalPointerLength, size), pointer),
      style.pointerPaint,
    );
    final double halfLabel = style.lineHeight(style.label) / 2;
    final double label = pointer.clamp(halfLabel, size.height - halfLabel);
    final List<double> notes = _paintNotes(canvas, size, label);
    _paintLabel(canvas, size, _trendLabel, style.label, label);
    _paintNumbers(canvas, size, label, notes);
  }

  RulerScale _scale(Size size) => RulerScale.fitting(
    unitExtent: _yOf(0, size) - _yOf(1, size),
    ticksPerStep: ruler.grid.ticksPerStep,
    minSpacing: RulerLayout.verticalMinTickSpacing,
  );

  /// The marks of the ruler that are multiples of [step] hundredths.
  Iterable<int> _marks(int step) sync* {
    const int hundredths = RulerScale.hundredths;
    final int last = (ruler.max * hundredths).round();
    for (
      int mark = (ruler.min * hundredths / step).ceil() * step;
      mark <= last;
      mark += step
    ) {
      yield mark;
    }
  }

  void _paintTicks(Canvas canvas, Size size) {
    final RulerScale scale = _scale(size);
    for (final int mark in _marks(scale.minor)) {
      final bool major = mark % scale.major == 0;
      final double length = major
          ? RulerLayout.verticalTickLengths.major
          : mark % scale.medium == 0
          ? RulerLayout.verticalTickLengths.medium
          : RulerLayout.verticalTickLengths.minor;
      final double y = _yOf(mark / RulerScale.hundredths, size);
      canvas.drawLine(
        Offset(_x(0, size), y),
        Offset(_x(length, size), y),
        major
            ? RulerStyle.tickPaint(
                style.tick.withValues(alpha: RulerLayout.lightTickOpacity),
                width: AppLayout.hairline,
              )
            : RulerStyle.tickPaint(style.tick),
      );
    }
  }

  /// Draws the notes beside the pointer's label at [pointer] and returns
  /// where they are.
  List<double> _paintNotes(Canvas canvas, Size size, double pointer) {
    final List<String> labels = _notes.keys.toList();
    final List<double?> places = placeRulerNotes(
      pointer: pointer,
      notes: <double>[
        for (final double value in _notes.values) _yOf(value, size),
      ],
      pointerHeight: style.lineHeight(style.label),
      noteHeight: style.lineHeight(style.note),
      height: size.height,
    );
    for (final (int index, double? y) in places.indexed) {
      if (y != null) {
        _paintLabel(canvas, size, labels[index], style.note, y);
      }
    }
    return places.nonNulls.toList();
  }

  /// Draws the numbers that keep clear of the other labels.
  void _paintNumbers(
    Canvas canvas,
    Size size,
    double pointer,
    List<double> notes,
  ) {
    final double height = style.lineHeight(style.note);
    final double pointerRoom = (height + style.lineHeight(style.label)) / 2;
    for (final int mark in _marks(_scale(size).major)) {
      final double y = _yOf(mark / RulerScale.hundredths, size);
      if ((y - pointer).abs() >= pointerRoom &&
          notes.every((double note) => (y - note).abs() >= height)) {
        _paintLabel(
          canvas,
          size,
          '${mark ~/ RulerScale.hundredths}',
          style.note,
          y,
        );
      }
    }
  }

  void _paintLabel(
    Canvas canvas,
    Size size,
    String text,
    TextStyle textStyle,
    double y,
  ) {
    final TextPainter painter = style.layOut(text, textStyle);
    final double x = _x(RulerLayout.verticalLabelInset, size);
    painter.paint(
      canvas,
      Offset(style.isRtl ? x - painter.width : x, y - painter.height / 2),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(_VerticalRulerPainter oldDelegate) =>
      oldDelegate.style != style ||
      oldDelegate.background != background ||
      oldDelegate.scaleLabel != scaleLabel ||
      oldDelegate.planLabel != planLabel ||
      oldDelegate.ruler.min != ruler.min ||
      oldDelegate.ruler.max != ruler.max ||
      oldDelegate.ruler.trend != ruler.trend ||
      oldDelegate.ruler.scale != ruler.scale ||
      oldDelegate.ruler.plan != ruler.plan ||
      oldDelegate.ruler.grid != ruler.grid ||
      oldDelegate.ruler.plotPadding != ruler.plotPadding;
}
