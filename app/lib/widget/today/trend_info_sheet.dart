import 'package:material_ui/material_ui.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/pages/settings_chart.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_sheet.dart';

/// Explains the trend; [isGaining] is set for the goal to gain weight.
Future<void> showTrendInfoSheet(
  BuildContext context, {
  required bool isGaining,
}) => showAppSheet<void>(
  context: context,
  builder: (_) => _TrendInfoSheet(isGaining: isGaining),
);

class _TrendInfoSheet extends StatelessWidget {
  const _TrendInfoSheet({required this.isGaining});

  final bool isGaining;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TextStyle style = Theme.of(context).textTheme.bodyLarge!;
    return AppSheet(
      title: l10n.trendAndScale,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppLayout.spaceLg,
          AppLayout.spaceXs,
          AppLayout.spaceLg,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppLayout.spaceMd,
          children: <Widget>[
            Text(l10n.trendExplanation, style: style),
            Text(
              isGaining ? l10n.trendLagGaining : l10n.trendLagLosing,
              style: style,
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => const ChartSettingsPage(),
                ),
              ),
              child: Text(l10n.changeSmoothing),
            ),
          ],
        ),
      ),
    );
  }
}
