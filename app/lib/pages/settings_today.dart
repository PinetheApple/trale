import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/today_row.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/today/today_row_name.dart';

/// Settings of the rows below the chart of Today.
class TodaySettingsPage extends StatelessWidget {
  /// Creates the page.
  const TodaySettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<TodayRow> rows = Provider.of<TraleNotifier>(context).todayRows;
    final bool isFull = rows.length >= maxTodayRows;
    return AppPage(
      title: l10n.todayScreen,
      children: <Widget>[
        GroupNote(l10n.todayRowsHint),
        GroupTitle(l10n.rowsShowing),
        if (rows.isEmpty) GroupNote(l10n.rowsNone) else _shown(context, rows),
        GroupTitle(l10n.rowsAdd),
        if (isFull) GroupNote(l10n.rowsFull),
        RowGroup(
          children: <Widget>[
            for (final TodayRow row in TodayRow.values)
              if (!rows.contains(row))
                AppListRow(
                  icon: PhosphorIconsBold.plus,
                  title: row.title(l10n),
                  subtitle: _note(context, row),
                  enabled: !isFull,
                  onTap: () => _store(context, <TodayRow>[...rows, row]),
                ),
          ],
        ),
      ],
    );
  }

  void _store(BuildContext context, List<TodayRow> rows) =>
      Provider.of<TraleNotifier>(context, listen: false).todayRows = rows;

  /// Why [row] does not show, null if it does.
  String? _note(BuildContext context, TodayRow row) =>
      row == TodayRow.lastReading &&
          Provider.of<TraleNotifier>(context).trendOnly
      ? context.l10n.hiddenByTrendOnly(setting: context.l10n.trendOnly)
      : null;

  Widget _shown(BuildContext context, List<TodayRow> rows) =>
      ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: rows.length,
        onReorderItem: (int from, int to) => _move(context, rows, from, to),
        itemBuilder: (BuildContext context, int index) =>
            _shownRow(context, rows, index),
      );

  void _move(BuildContext context, List<TodayRow> rows, int from, int to) {
    final List<TodayRow> moved = List<TodayRow>.of(rows);
    moved.insert(to, moved.removeAt(from));
    _store(context, moved);
  }

  Widget _shownRow(BuildContext context, List<TodayRow> rows, int index) {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final String title = rows[index].title(l10n);
    final String? note = _note(context, rows[index]);
    return Padding(
      key: ValueKey<TodayRow>(rows[index]),
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceSm),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: () => _store(context, <TodayRow>[
              for (final TodayRow row in rows)
                if (row != rows[index]) row,
            ]),
            tooltip: l10n.removeRow(row: title),
            icon: const Icon(PhosphorIconsBold.minus),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.rowTitle),
                if (note != null)
                  Text(
                    note,
                    style: theme.textTheme.bodyMedium!.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: index == 0
                ? null
                : () => _move(context, rows, index, index - 1),
            tooltip: l10n.moveRowUp(row: title),
            icon: const Icon(PhosphorIconsRegular.arrowUp),
          ),
          IconButton(
            onPressed: index == rows.length - 1
                ? null
                : () => _move(context, rows, index, index + 1),
            tooltip: l10n.moveRowDown(row: title),
            icon: const Icon(PhosphorIconsRegular.arrowDown),
          ),
          _handle(theme, index),
        ],
      ),
    );
  }

  /// The arrows do the same for screen readers.
  Widget _handle(ThemeData theme, int index) => ExcludeSemantics(
    child: ReorderableDragStartListener(
      index: index,
      child: SizedBox.square(
        dimension: AppLayout.touchTarget,
        child: Icon(
          PhosphorIconsBold.dotsSixVertical,
          size: AppLayout.iconSize,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}
