import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/diary.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/app_header.dart';
import 'package:trale/widget/diary/diary_list.dart';
import 'package:trale/widget/empty_state.dart';
import 'package:trale/widget/log/day_sheet.dart';
import 'package:trale/widget/log/log_sheet.dart';
import 'package:trale/widget/weight_texts.dart';

/// All entries by month, with a search over their notes.
class DiaryScreen extends StatefulWidget {
  /// Creates the screen.
  const DiaryScreen({
    required this.onSearching,
    required this.profileButton,
    super.key,
  });

  /// Called when the search opens or closes.
  final ValueChanged<bool> onSearching;

  /// Opens the settings.
  final Widget profileButton;

  @override
  State<DiaryScreen> createState() => DiaryScreenState();
}

/// State of a [DiaryScreen], which other screens open at a day.
class DiaryScreenState extends State<DiaryScreen> {
  final TextEditingController _search = TextEditingController();
  bool _isSearching = false;
  DateTime? _startDay;

  /// Counts the jumps to a day, each of which starts the list anew.
  int _jumps = 0;

  List<SortedMeasurement>? _entries;
  List<DiaryItem> _items = const <DiaryItem>[];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Shows the entry of [day] at the top.
  void showDay(DateTime day) {
    closeSearch();
    setState(() {
      _startDay = day;
      _jumps++;
    });
  }

  /// Goes back from the search to all entries.
  void closeSearch() => _setSearching(false);

  void _setSearching(bool isSearching) {
    if (_isSearching == isSearching) {
      return;
    }
    setState(() {
      _isSearching = isSearching;
      _search.clear();
    });
    widget.onSearching(isSearching);
  }

  Future<void> _chooseDay() async {
    final DateTime? day = await showDaySheet(
      context,
      title: context.l10n.goToDay,
      confirmLabel: (String day) => context.l10n.goToChosenDay(day: day),
      selected: _startDay ?? DateTime.now(),
    );
    if (day != null && mounted) {
      showDay(day);
    }
  }

  /// The lines, worked out once for every change of the entries.
  List<DiaryItem> _itemsOf(List<SortedMeasurement> entries) {
    if (!identical(entries, _entries)) {
      _entries = entries;
      _items = diaryItems(entries);
    }
    return _items;
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Measurement>>(
    stream: MeasurementDatabase().streamController.stream,
    builder: (BuildContext context, _) {
      final List<SortedMeasurement> entries =
          MeasurementDatabase().sortedMeasurements;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _header(context, isEmpty: entries.isEmpty),
          if (_isSearching) _searchField(context),
          Expanded(
            child: entries.isEmpty
                ? SingleChildScrollView(child: _empty(context))
                : _isSearching
                ? _results(context, entries)
                : DiaryList(
                    key: ValueKey<int>(_jumps),
                    items: _itemsOf(entries),
                    startDay: _startDay,
                    header: _week(context, entries),
                  ),
          ),
        ],
      );
    },
  );

  Widget _header(BuildContext context, {required bool isEmpty}) => AppHeader(
    title: context.l10n.navDiary,
    actions: <Widget>[
      if (!isEmpty) ...<Widget>[
        IconButton(
          onPressed: () => _setSearching(!_isSearching),
          isSelected: _isSearching,
          tooltip: context.l10n.searchNotes,
          color: Theme.of(context).colorScheme.onSurface,
          icon: const Icon(PhosphorIconsRegular.magnifyingGlass),
        ),
        IconButton(
          onPressed: _chooseDay,
          tooltip: context.l10n.goToDay,
          color: Theme.of(context).colorScheme.onSurface,
          icon: const Icon(PhosphorIconsRegular.calendarBlank),
        ),
      ],
      widget.profileButton,
    ],
  );

  Widget _empty(BuildContext context) => EmptyState(
    title: context.l10n.emptyDiaryTitle,
    text: context.l10n.emptyDiaryText,
    buttonLabel: context.l10n.logFirstWeight,
    onPressed: () => showLogSheet(context),
  );

  Widget _searchField(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppLayout.spaceLg,
      AppLayout.spaceXs,
      AppLayout.spaceLg,
      AppLayout.spaceSm,
    ),
    child: TextField(
      controller: _search,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: context.l10n.searchNotes,
        prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass),
        suffixIcon: IconButton(
          onPressed: closeSearch,
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          icon: const Icon(PhosphorIconsRegular.x),
        ),
      ),
    ),
  );

  Widget _results(BuildContext context, List<SortedMeasurement> entries) {
    final String query = _search.text.trim();
    final List<DiaryEntry> found = searchDiary(entries, query);
    return found.isEmpty
        ? SingleChildScrollView(child: _nothingFound(context, query))
        : DiaryList(items: found, query: query);
  }

  Widget _nothingFound(BuildContext context, String query) => Padding(
    padding: const EdgeInsets.all(AppLayout.spaceLg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          liveRegion: true,
          child: Text(
            query.isEmpty
                ? context.l10n.noNotes
                : context.l10n.noNotesWith(query: query),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (query.isNotEmpty)
          TextButton(
            onPressed: () => setState(_search.clear),
            style: const ButtonStyle(
              padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                EdgeInsets.zero,
              ),
            ),
            child: Text(context.l10n.clearSearch),
          ),
      ],
    ),
  );

  Widget _week(BuildContext context, List<SortedMeasurement> entries) {
    final bool isTrendOnly = Provider.of<TraleNotifier>(context).trendOnly;
    final DiaryWeek? week = diaryWeek(
      entries,
      MeasurementInterpolation(),
      today: DateTime.now(),
      hasTrend: daysWithEntries(entries) >= trendFirstDays,
    );
    if (week == null || isTrendOnly && week.change == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.spaceLg,
        AppLayout.spaceSm,
        AppLayout.spaceLg,
        0,
      ),
      child: Text(
        _weekText(context, week),
        style: Theme.of(context).textTheme.sentence,
      ),
    );
  }

  String _weekText(BuildContext context, DiaryWeek week) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final String lowest = notifier.weightText(week.low, showUnit: false);
    final String highest = notifier.weightText(week.high, showUnit: false);
    final String readings = lowest == highest
        ? l10n.weekReading(weight: lowest)
        : l10n.weekReadings(lowest: lowest, highest: highest);
    final double? change = week.change;
    if (change == null) {
      return readings;
    }
    final String trend = notifier.isShownAsZero(change)
        ? l10n.weekTrendSteady
        : change < 0
        ? l10n.weekTrendDown(weight: notifier.distanceText(change))
        : l10n.weekTrendUp(weight: notifier.distanceText(change));
    return notifier.trendOnly ? trend : '$trend $readings';
  }
}
