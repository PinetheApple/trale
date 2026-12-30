import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/l10n_extension.dart';

/// The field for the note of an entry.
class NoteField extends StatelessWidget {
  /// Creates the field.
  const NoteField({
    required this.controller,
    this.autofocus = false,
    super.key,
  });

  /// Holds the note.
  final TextEditingController controller;

  /// Whether to start with typing.
  final bool autofocus;

  /// Lines the field grows to before it scrolls.
  static const int _maxLines = 4;

  /// Share of the longest note from which the count shows.
  static const double _countFrom = 0.8;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: autofocus,
    minLines: 1,
    maxLines: _maxLines,
    maxLength: maxNoteLength,
    // Without line breaks, which a text type with several lines allows.
    keyboardType: TextInputType.text,
    textInputAction: TextInputAction.done,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(
      hintText: context.l10n.addNote,
      prefixIcon: const Icon(PhosphorIconsRegular.notePencil),
    ),
    buildCounter:
        (
          BuildContext context, {
          required int currentLength,
          required int? maxLength,
          required bool isFocused,
        }) => isFocused && currentLength >= maxLength! * _countFrom
        ? Text('$currentLength/$maxLength')
        : null,
  );
}
