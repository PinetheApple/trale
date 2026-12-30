import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/diary.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/body/body_texts.dart';
import 'package:trale/widget/diary/diary_day_label.dart';
import 'package:trale/widget/log/log_sheet.dart';

/// The measurements of a day in the diary; a tap changes them.
class DiaryBodyRow extends StatelessWidget {
  /// Creates the row of [item].
  const DiaryBodyRow({
    required this.item,
    required this.words,
    required this.showsMonth,
    super.key,
  });

  /// The measurements.
  final DiaryBody item;

  /// Writes the dates.
  final DateWords words;

  /// Whether the month is below the day instead of the weekday.
  final bool showsMonth;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: () => showEditMeasurements(context, item.records),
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
              DiaryDayLabel(
                date: item.date,
                words: words,
                showsMonth: showsMonth,
              ),
              Expanded(
                child: Text(
                  Provider.of<TraleNotifier>(
                    context,
                  ).bodyList(context.l10n, item.records),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
