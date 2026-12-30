import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/body_history.dart';
import 'package:trale/core/body_measurement.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/body/body_sparkline.dart';
import 'package:trale/widget/body/body_texts.dart';

/// A measurement in the list: its change, a small chart and the last value.
class BodyRow extends StatelessWidget {
  /// Creates the row of [part] with its [entries], which are newest first.
  const BodyRow({
    required this.part,
    required this.entries,
    required this.onTap,
    super.key,
  });

  /// What was measured.
  final BodyPart part;

  /// All entries.
  final List<BodyMeasurement> entries;

  /// Opens the measurement.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isStacked =
        MediaQuery.textScalerOf(context).scale(1) >= AppLayout.stackedTextScale;
    final List<Widget> numbers = <Widget>[
      if (entries.length > 1) BodySparkline(entries: recentEntries(entries)),
      if (entries.isNotEmpty) _value(context),
    ];
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: BodyLayout.rowHeight),
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsets.symmetric(
              horizontal: AppLayout.spaceLg,
              vertical: AppLayout.rowPadding,
            ),
            child: isStacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _titles(context),
                      Wrap(
                        spacing: AppLayout.spaceLg,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: numbers,
                      ),
                    ],
                  )
                : Row(
                    spacing: AppLayout.spaceLg,
                    children: <Widget>[
                      Expanded(child: _titles(context)),
                      ...numbers,
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _titles(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(part.title(l10n), style: theme.textTheme.rowTitle),
        Text(
          entries.isEmpty
              ? l10n.notMeasuredYet
              : Provider.of<TraleNotifier>(context).recentBodyChange(
                  l10n,
                  DateWords.of(context),
                  part,
                  recentChange(entries),
                ),
          style: theme.textTheme.bodyMedium!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _value(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: MediaQuery.textScalerOf(context).scale(BodyLayout.valueWidth),
      ),
      child: Text.rich(
        TextSpan(
          text: notifier.bodyUnit(part).format(entries.first.value),
          style: theme.textTheme.headlineMedium,
          children: <InlineSpan>[
            TextSpan(
              text: ' ${notifier.bodyUnit(part).symbol}',
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        // A number goes before its unit in every language.
        textDirection: TextDirection.ltr,
        textAlign: Directionality.of(context) == TextDirection.ltr
            ? TextAlign.right
            : TextAlign.left,
      ),
    );
  }
}
