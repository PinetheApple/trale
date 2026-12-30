import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/trends/period_sheet.dart';

/// The period of Trends, which a tap changes, and its length.
class PeriodBar extends StatelessWidget {
  /// Creates the bar for the days [from] to [to].
  const PeriodBar({required this.from, required this.to, super.key});

  /// First day.
  final DateTime from;

  /// Last day.
  final DateTime to;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
      child: Wrap(
        spacing: AppLayout.spaceMd,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Semantics(
            hint: l10n.choosePeriod,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.square(AppLayout.touchTarget),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppLayout.fieldPadding,
                ),
                textStyle: theme.textTheme.titleSmall,
              ),
              onPressed: () => showPeriodSheet(context),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppLayout.spaceSm,
                children: <Widget>[
                  Flexible(child: Text(_name(context))),
                  const Icon(
                    PhosphorIconsBold.caretDown,
                    size: AppLayout.chevronSize,
                  ),
                ],
              ),
            ),
          ),
          Text(
            l10n.dayCount(count: daysBetween(from, to)),
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  String _name(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final DateWords words = DateWords.of(context);
    final StatsRange range = Provider.of<TraleNotifier>(context).statsRange;
    if (range.days != null) {
      return periodName(l10n, range);
    }
    if (range == StatsRange.custom) {
      final ({String from, String to}) days = words.range(from, to);
      return l10n.dayRange(from: days.from, to: days.to);
    }
    return l10n.sinceDay(day: words.day(from));
  }
}
