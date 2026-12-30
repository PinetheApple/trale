import 'package:material_ui/material_ui.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/diary.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/diary/diary_body_row.dart';
import 'package:trale/widget/diary/diary_entry_row.dart';
import 'package:trale/widget/diary/diary_gap_row.dart';
import 'package:trale/widget/diary/diary_milestone_row.dart';
import 'package:trale/widget/list_rows.dart';

/// The lines of the diary below a [header].
///
/// It is built around [startDay], so that it opens at any day without laying
/// out the years before it.
class DiaryList extends StatefulWidget {
  /// Creates the list of [items].
  const DiaryList({
    required this.items,
    this.header = const SizedBox.shrink(),
    this.startDay,
    this.query,
    super.key,
  });

  /// The lines, newest first.
  final List<DiaryItem> items;

  /// Scrolls away above the lines.
  final Widget header;

  /// The day at the top before scrolling, null for the start of the list.
  final DateTime? startDay;

  /// What was searched for, null outside the search.
  final String? query;

  @override
  State<DiaryList> createState() => _DiaryListState();
}

class _DiaryListState extends State<DiaryList> {
  static const Key _centerKey = ValueKey<String>('diary start');

  final ScrollController _controller = ScrollController();

  /// Key of the entry whose buttons show.
  Object? _openEntry;

  /// Lines above the one the list is built around, the header among them.
  int get _above => switch (widget.startDay) {
    final DateTime day => diaryIndexOf(widget.items, day) + 1,
    null => 0,
  };

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle(Object? key) =>
      setState(() => _openEntry = _openEntry == key ? null : key);

  @override
  Widget build(BuildContext context) {
    final int above = _above;
    final DateWords words = DateWords.of(context);
    return Scrollbar(
      controller: _controller,
      child: CustomScrollView(
        controller: _controller,
        center: _centerKey,
        slivers: <Widget>[
          SliverList.builder(
            itemCount: above,
            itemBuilder: (BuildContext context, int index) =>
                _line(above - 1 - index, words),
          ),
          SliverList.builder(
            key: _centerKey,
            itemCount: widget.items.length + 1 - above,
            itemBuilder: (BuildContext context, int index) =>
                _line(above + index, words),
          ),
          const SliverPadding(
            padding: EdgeInsets.only(bottom: AppLayout.spaceLg),
          ),
        ],
      ),
    );
  }

  Widget _line(int line, DateWords words) {
    if (line == 0) {
      return widget.header;
    }
    return switch (widget.items[line - 1]) {
      DiaryMonth(:final DateTime date) => GroupTitle(words.month(date)),
      DiaryGap(:final DateTime from, :final DateTime to) => DiaryGapRow(
        text: _gapText(from, to, words),
      ),
      final DiaryMilestone item => _milestone(item, words),
      final DiaryBody item => _ruled(
        DiaryBodyRow(
          item: item,
          words: words,
          showsMonth: widget.query != null,
        ),
      ),
      final DiaryEntry item => _ruled(
        DiaryEntryRow(
          item: item,
          words: words,
          query: widget.query,
          isOpen: _openEntry == item.entry.key,
          onToggle: () => _toggle(item.entry.key),
        ),
      ),
    };
  }

  Widget _milestone(DiaryMilestone item, DateWords words) {
    final bool isSearch = widget.query != null;
    final Widget row = DiaryMilestoneRow(
      item: item,
      words: words,
      showsMonth: isSearch,
    );
    // Only in the search can several follow each other.
    return isSearch ? _ruled(row) : row;
  }

  /// [row] below a hairline.
  Widget _ruled(Widget row) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const Divider(indent: AppLayout.spaceLg, endIndent: AppLayout.spaceLg),
      row,
    ],
  );

  String _gapText(DateTime from, DateTime to, DateWords words) {
    final ({String from, String to}) range = words.range(from, to);
    return daysBetween(from, to) == 1
        ? context.l10n.gapTwoDays(from: range.from, to: range.to)
        : context.l10n.gapDays(from: range.from, to: range.to);
  }
}
