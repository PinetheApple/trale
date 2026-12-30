import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/weight_texts.dart';

/// Heights in cm that can be right.
const ({double min, double max}) _heights = (min: 100, max: 250);

/// A height in cm to show how one is written.
const double _exampleHeight = 178;

/// Settings of the name and the height.
class ProfileSettingsPage extends StatelessWidget {
  /// Creates the page.
  const ProfileSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final double? height = notifier.userHeight;
    return AppPage(
      title: l10n.profile,
      children: <Widget>[
        RowGroup(
          children: <Widget>[
            AppListRow(
              title: l10n.nameLabel,
              value: notifier.userName.isEmpty
                  ? l10n.notSet
                  : notifier.userName,
              onTap: () => _changeName(context, notifier),
              showChevron: true,
            ),
            AppListRow(
              title: l10n.heightLabel,
              subtitle: l10n.heightHint,
              value: height == null ? l10n.notSet : notifier.heightText(height),
              onTap: () => _changeHeight(context, notifier),
              showChevron: true,
            ),
          ],
        ),
        GroupNote(l10n.profileHint),
      ],
    );
  }

  Future<void> _changeName(BuildContext context, TraleNotifier notifier) =>
      showAppSheet<void>(
        context: context,
        builder: (_) => _TextSheet(
          title: context.l10n.nameLabel,
          text: notifier.userName,
          keyboardType: TextInputType.name,
          onSave: (String name) {
            notifier.userName = name.trim();
            return null;
          },
        ),
      );

  Future<void> _changeHeight(BuildContext context, TraleNotifier notifier) {
    final AppLocalizations l10n = context.l10n;
    final TraleUnitHeight unit = notifier.heightUnit;
    final double? height = notifier.userHeight;
    return showAppSheet<void>(
      context: context,
      builder: (_) => _TextSheet(
        title: l10n.heightLabel,
        text: height == null ? '' : unit.heightToString(height),
        suffix: unit.suffixText,
        keyboardType: unit == TraleUnitHeight.metric
            ? TextInputType.number
            : TextInputType.text,
        onSave: (String text) {
          if (text.trim().isEmpty && notifier.userHeight == null) {
            return null;
          }
          // Cannot be cleared, as that could lower the limit for the target.
          final double? height = unit.parseHeight(text.trim());
          if (height == null ||
              height < _heights.min ||
              height > _heights.max) {
            return l10n.heightNotRead(
              example: unit.heightToString(_exampleHeight),
            );
          }
          notifier.userHeight = height;
          return null;
        },
      ),
    );
  }
}

/// Changes a text in a sheet.
class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.title,
    required this.text,
    required this.keyboardType,
    required this.onSave,
    this.suffix,
  });

  final String title;
  final String text;
  final String? suffix;
  final TextInputType keyboardType;

  /// Stores the text, or returns why it cannot.
  final String? Function(String text) onSave;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.text,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final String? error = widget.onSave(_controller.text);
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: widget.title,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.spaceLg,
        AppLayout.spaceSm,
        AppLayout.spaceLg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppLayout.spaceMd,
        children: <Widget>[
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: widget.keyboardType,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: widget.title,
              suffixText: widget.suffix,
              errorText: _error,
            ),
            onSubmitted: (_) => _save(),
          ),
          FilledButton(onPressed: _save, child: Text(context.l10n.save)),
        ],
      ),
    ),
  );
}
