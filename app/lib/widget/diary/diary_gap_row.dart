import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';

/// Days without entries, below a dashed line.
class DiaryGapRow extends StatelessWidget {
  /// Creates the row with [text].
  const DiaryGapRow({required this.text, super.key});

  /// Which days they are.
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
      child: CustomPaint(
        painter: _DashPainter(theme.colorScheme.outline),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start:
                MediaQuery.textScalerOf(
                  context,
                ).scale(AppLayout.diaryDayWidth) +
                AppLayout.spaceSm,
            top: AppLayout.spaceLg,
            bottom: AppLayout.spaceLg,
          ),
          child: Text(
            text,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  /// Length of a dash and of the gap after it.
  static const double _dash = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = AppLayout.hairline;
    for (double x = 0; x < size.width; x += 2 * _dash) {
      canvas.drawLine(Offset(x, 0), Offset(x + _dash, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => oldDelegate.color != color;
}
