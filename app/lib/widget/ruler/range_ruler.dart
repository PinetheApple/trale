import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';

/// A ruler that shows where [value] sits against a highlighted range.
class RangeRuler extends StatelessWidget {
  /// Creates a ruler around the range from [lower] to [upper].
  const RangeRuler({
    required this.value,
    required this.lower,
    required this.upper,
    required this.grid,
    required this.semanticLabel,
    super.key,
  }) : assert(lower <= upper, 'The range must not be inverted');

  /// The value the pointer is at.
  final double value;

  /// Lower end of the range.
  final double lower;

  /// Upper end of the range.
  final double upper;

  /// The values of the ticks.
  final RulerGrid grid;

  /// The value and the range, for screen readers.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final RulerStyle style = RulerStyle.of(
      context,
      label: Theme.of(context).textTheme.bodySmall!.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
    final _RangeRulerPainter painter = _RangeRulerPainter(this, style);
    return Semantics(
      label: semanticLabel,
      image: true,
      child: CustomPaint(
        size: Size(double.infinity, painter.height),
        painter: painter,
      ),
    );
  }
}

class _RangeRulerPainter extends CustomPainter {
  _RangeRulerPainter(this.ruler, this.style);

  final RangeRuler ruler;
  final RulerStyle style;

  static double get _pointerLength =>
      RulerLayout.rangeTickLengths.major + 2 * RulerLayout.rangePointerOverlap;

  double get _labelTop => _pointerLength + RulerLayout.labelGap;

  double get height => _labelTop + style.lineHeight(style.label);

  /// Middle of the range, in ticks.
  double get _center =>
      (ruler.lower + ruler.upper) / 2 * ruler.grid.ticksPerStep;

  /// Distance of the ticks, smaller if the range or the value would not fit.
  double _spacing(double width) {
    final double reach =
        max(ruler.upper, ruler.value) * ruler.grid.ticksPerStep - _center;
    final double back =
        _center - min(ruler.lower, ruler.value) * ruler.grid.ticksPerStep;
    // Leaves room for half a number beside the outermost mark.
    return min(
      RulerLayout.rangeTickSpacing,
      (width / 2 - AppLayout.spaceLg) / max(reach, back),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final double spacing = _spacing(size.width);
    double xOf(double index) {
      final double distance = (index - _center) * spacing;
      return size.width / 2 + (style.isRtl ? -distance : distance);
    }

    double xOfValue(double value) => xOf(value * ruler.grid.ticksPerStep);

    const double top = RulerLayout.rangePointerOverlap;
    canvas.drawRect(
      Rect.fromPoints(
        Offset(xOfValue(ruler.lower), top),
        Offset(xOfValue(ruler.upper), top + RulerLayout.rangeHeight),
      ),
      Paint()..color = style.range,
    );
    final double reach = size.width / 2 / spacing;
    for (
      int index = max(0, (_center - reach).ceil());
      index <= _center + reach;
      index++
    ) {
      _paintTick(canvas, index, xOf(index.toDouble()));
    }
    final double x = xOfValue(ruler.value);
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, _pointerLength),
      style.pointerPaint,
    );
    for (final double end in <double>[ruler.lower, ruler.upper]) {
      paintCenteredText(
        canvas,
        style,
        ruler.grid.format(end),
        style.label,
        x: xOfValue(end),
        top: _labelTop,
      );
    }
  }

  void _paintTick(Canvas canvas, int index, double x) {
    const ({double minor, double medium, double major}) lengths =
        RulerLayout.rangeTickLengths;
    final double length = ruler.grid.isMajor(index)
        ? lengths.major
        : ruler.grid.isMedium(index)
        ? lengths.medium
        : lengths.minor;
    const double top = RulerLayout.rangePointerOverlap;
    canvas.drawLine(
      Offset(x, top),
      Offset(x, top + length),
      RulerStyle.tickPaint(
        style.tick.withValues(alpha: RulerLayout.lightTickOpacity),
        width: AppLayout.hairline,
      ),
    );
  }

  @override
  bool shouldRepaint(_RangeRulerPainter oldDelegate) =>
      oldDelegate.style != style ||
      oldDelegate.ruler.value != ruler.value ||
      oldDelegate.ruler.lower != ruler.lower ||
      oldDelegate.ruler.upper != ruler.upper ||
      oldDelegate.ruler.grid != ruler.grid;
}
