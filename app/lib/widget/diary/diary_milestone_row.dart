import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/diary.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/pages/milestone_page.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/diary/diary_day_label.dart';
import 'package:trale/widget/goal/milestone_texts.dart';

/// A milestone in the diary; a tap opens its page.
class DiaryMilestoneRow extends StatelessWidget {
  /// Creates the row of [item].
  const DiaryMilestoneRow({
    required this.item,
    required this.words,
    required this.showsMonth,
    super.key,
  });

  /// The milestone.
  final DiaryMilestone item;

  /// Writes the dates.
  final DateWords words;

  /// Whether the month is below the day instead of the weekday.
  final bool showsMonth;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Widget flag = Icon(
      PhosphorIconsFill.flag,
      size: AppLayout.iconSize,
      color: colors.onPrimaryContainer,
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: colors.primaryContainer,
          child: InkWell(
            onTap: () =>
                openPage(context, MilestonePage(milestone: item.milestone)),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: AppLayout.diaryRowHeight,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppLayout.spaceLg,
                vertical: AppLayout.diaryRowPadding,
              ),
              child: Row(
                spacing: AppLayout.spaceSm,
                children: <Widget>[
                  if (item.showsDay)
                    DiaryDayLabel(
                      date: item.date,
                      words: words,
                      showsMonth: showsMonth,
                      color: colors.onPrimaryContainer,
                    )
                  else
                    SizedBox(
                      width: MediaQuery.textScalerOf(
                        context,
                      ).scale(AppLayout.diaryDayWidth),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: flag,
                      ),
                    ),
                  Expanded(child: _texts(context)),
                  if (item.showsDay) flag,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _texts(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = theme.colorScheme.onPrimaryContainer;
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final Milestone milestone = item.milestone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          notifier.milestoneTitle(l10n, milestone),
          style: theme.textTheme.titleMedium!.copyWith(color: color),
        ),
        Text(
          notifier.milestonePlace(l10n, milestone),
          style: theme.textTheme.bodyMedium!.copyWith(color: color),
        ),
      ],
    );
  }
}
