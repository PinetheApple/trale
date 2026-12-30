/// Drawing shared by the rulers.
library;

import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';

/// Colours and text styles of a ruler.
@immutable
class RulerStyle {
  /// Creates a style.
  const RulerStyle({
    required this.tick,
    required this.majorTick,
    required this.pointer,
    required this.range,
    required this.label,
    required this.note,
    required this.textScaler,
    required this.textDirection,
  });

  /// The style in the theme of [context], with numbers in [label].
  factory RulerStyle.of(BuildContext context, {required TextStyle label}) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return RulerStyle(
      tick: colors.outline,
      majorTick: colors.onSurface,
      pointer: colors.primary,
      range: colors.primaryContainer.withValues(
        alpha: RulerLayout.lightTickOpacity,
      ),
      label: label,
      note: theme.textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    );
  }

  /// Colour of the ticks.
  final Color tick;

  /// Colour of the ticks at whole numbers of a ruler that sets a value.
  final Color majorTick;

  /// Colour of the pointer.
  final Color pointer;

  /// Colour of a highlighted range.
  final Color range;

  /// Style of the numbers.
  final TextStyle label;

  /// Style of the notes beside the pointer.
  final TextStyle note;

  /// Scale of the text.
  final TextScaler textScaler;

  /// Direction in which the values rise.
  final TextDirection textDirection;

  /// Whether the values rise to the left.
  bool get isRtl => textDirection == TextDirection.rtl;

  /// [text] laid out in [style]; the caller disposes it.
  TextPainter layOut(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: textDirection,
    textScaler: textScaler,
    maxLines: 1,
  )..layout();

  /// Height of a line in [style].
  double lineHeight(TextStyle style) {
    final TextPainter painter = layOut('0', style);
    final double height = painter.height;
    painter.dispose();
    return height;
  }

  /// Paint of the ticks in [color].
  static Paint tickPaint(Color color, {double width = RulerLayout.tickWidth}) =>
      Paint()
        ..color = color
        ..strokeWidth = width;

  /// Paint of the pointer.
  Paint get pointerPaint => Paint()
    ..color = pointer
    ..strokeWidth = RulerLayout.pointerWidth
    ..strokeCap = StrokeCap.round;

  @override
  bool operator ==(Object other) =>
      other is RulerStyle &&
      other.tick == tick &&
      other.majorTick == majorTick &&
      other.pointer == pointer &&
      other.range == range &&
      other.label == label &&
      other.note == note &&
      other.textScaler == textScaler &&
      other.textDirection == textDirection;

  @override
  int get hashCode => Object.hash(
    tick,
    majorTick,
    pointer,
    range,
    label,
    note,
    textScaler,
    textDirection,
  );
}

/// Draws [text] centred on [x] with its top at [top].
void paintCenteredText(
  Canvas canvas,
  RulerStyle style,
  String text,
  TextStyle textStyle, {
  required double x,
  required double top,
}) {
  final TextPainter painter = style.layOut(text, textStyle);
  painter.paint(canvas, Offset(x - painter.width / 2, top));
  painter.dispose();
}
