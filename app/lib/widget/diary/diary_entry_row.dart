import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/diary.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_component_themes.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/body/body_texts.dart';
import 'package:trale/widget/diary/diary_day_label.dart';
import 'package:trale/widget/log/entry_actions.dart';
import 'package:trale/widget/log/log_sheet.dart';
import 'package:trale/widget/weight_texts.dart';

/// An entry of the diary; its buttons show while it [isOpen].
class DiaryEntryRow extends StatelessWidget {
  /// Creates the row of [item].
  const DiaryEntryRow({
    required this.item,
    required this.words,
    required this.isOpen,
    required this.onToggle,
    this.query,
    super.key,
  });

  /// The entry.
  final DiaryEntry item;

  /// Writes the dates.
  final DateWords words;

  /// Whether the buttons show.
  final bool isOpen;

  /// Called to show or hide the buttons.
  final VoidCallback onToggle;

  /// What was searched for, null outside the search.
  final String? query;

  Measurement get _measurement => item.entry.measurement;

  bool get _offersNote =>
      query == null &&
      _measurement.note == null &&
      item.date.sameDay(words.today);

  @override
  Widget build(BuildContext context) {
    // The button for a note stays a control of its own for screen readers.
    final Widget row = _row(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GestureDetector(
          // Swiping either way does what a tap does.
          onHorizontalDragEnd: (_) => onToggle(),
          child: _offersNote ? row : MergeSemantics(child: row),
        ),
        if (isOpen) _buttons(context),
      ],
    );
  }

  Widget _row(BuildContext context) => Semantics(
    button: true,
    expanded: isOpen,
    child: InkWell(
      onTap: onToggle,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppLayout.diaryRowHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: AppLayout.spaceLg,
          vertical: AppLayout.diaryRowPadding,
        ),
        child: Row(
          spacing: AppLayout.spaceSm,
          children: <Widget>[
            DiaryDayLabel(
              date: item.isFirstOfDay ? item.date : null,
              words: words,
              showsMonth: query != null,
            ),
            Expanded(child: _text(context)),
            if (!Provider.of<TraleNotifier>(context).trendOnly)
              _weight(context),
          ],
        ),
      ),
    ),
  );

  Widget _text(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? note = _measurement.note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (note != null)
          Text.rich(
            _highlighted(note, theme.colorScheme),
            style: theme.textTheme.bodyLarge,
          ),
        if (_offersNote) _noteButton(context),
        if (item.body.isNotEmpty) _faint(context, _bodyText(context)),
        if (item.sharesDay ||
            isOpen ||
            (note == null && !_offersNote && item.body.isEmpty))
          _faint(context, TimeOfDay.fromDateTime(item.date).format(context)),
      ],
    );
  }

  String _bodyText(BuildContext context) =>
      Provider.of<TraleNotifier>(context).bodyList(context.l10n, item.body);

  Widget _faint(BuildContext context, String text) => Text(
    text,
    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );

  /// [note] with every match of [query] marked.
  TextSpan _highlighted(String note, ColorScheme colors) {
    final String query = this.query ?? '';
    if (query.isEmpty) {
      return TextSpan(text: note);
    }
    final TextStyle mark = TextStyle(
      backgroundColor: colors.primaryContainer,
      color: colors.onPrimaryContainer,
    );
    final List<TextSpan> spans = <TextSpan>[];
    int from = 0;
    for (final Match match in matchesOf(note, query)) {
      spans
        ..add(TextSpan(text: note.substring(from, match.start)))
        ..add(TextSpan(text: match[0], style: mark));
      from = match.end;
    }
    return TextSpan(
      children: <TextSpan>[
        ...spans,
        TextSpan(text: note.substring(from)),
      ],
    );
  }

  Widget _noteButton(BuildContext context) => TextButton.icon(
    onPressed: () => showEditSheet(context, item.entry, focusNote: true),
    style: const ButtonStyle(
      padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(EdgeInsets.zero),
    ),
    icon: const Icon(PhosphorIconsRegular.notePencil),
    label: Text(
      context.l10n.addNote,
      style: Theme.of(context).textTheme.rowTitle.copyWith(
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );

  Widget _weight(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return Text(
      notifier.weightText(_measurement.weight, showUnit: false),
      semanticsLabel: notifier.weightText(_measurement.weight),
      style: Theme.of(
        context,
      ).textTheme.sentence.copyWith(fontWeight: FontWeight.w600),
    );
  }

  Widget _buttons(BuildContext context) {
    final ButtonStyle size = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll<Size>(
        Size(AppLayout.touchTarget, AppLayout.smallButtonHeight),
      ),
      iconSize: const WidgetStatePropertyAll<double>(AppLayout.buttonIconSize),
      textStyle: WidgetStatePropertyAll<TextStyle>(
        Theme.of(context).textTheme.titleSmall!,
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.spaceLg,
        vertical: AppLayout.spaceSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppLayout.spaceSm,
        children: <Widget>[
          Row(
            spacing: AppLayout.spaceSm,
            children: <Widget>[
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => showEditSheet(context, item.entry),
                  style: size,
                  icon: const Icon(PhosphorIconsBold.pencilSimple),
                  label: Text(context.l10n.edit),
                ),
              ),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => deleteEntry(context, item.entry),
                  style: size.merge(dangerButtonStyle(context)),
                  icon: const Icon(PhosphorIconsBold.trash),
                  label: Text(context.l10n.delete),
                ),
              ),
            ],
          ),
          if (item.body.isNotEmpty)
            ElevatedButton.icon(
              onPressed: () => showEditMeasurements(context, item.body),
              style: size,
              icon: const Icon(PhosphorIconsBold.ruler),
              label: Text(context.l10n.editMeasurements),
            ),
        ],
      ),
    );
  }
}
