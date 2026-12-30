import 'package:material_ui/material_ui.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_sheet.dart';

/// Explains which files can be imported.
Future<void> showFormatsSheet(BuildContext context) =>
    showAppSheet<void>(context: context, builder: (_) => const _FormatsSheet());

class _FormatsSheet extends StatelessWidget {
  const _FormatsSheet();

  static const List<String> _txtExamples = <String>[
    '2025-12-24T16:00 67.9',
    '2025-12-24 67.9',
  ];

  static const List<String> _csvExamples = <String>[
    'dateTime,weight',
    '2025-12-24 16:00,67.9',
  ];

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppSheet(
      title: l10n.whichFormats,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppLayout.spaceXs,
          children: <Widget>[
            ..._format(context, '.json', l10n.formatJson),
            ..._format(context, '.txt', l10n.formatTxt, _txtExamples),
            ..._format(context, '.csv', l10n.formatCsv, _csvExamples),
          ],
        ),
      ),
    );
  }

  List<Widget> _format(
    BuildContext context,
    String name,
    String text, [
    List<String> examples = const <String>[],
  ]) {
    final ThemeData theme = Theme.of(context);
    return <Widget>[
      const SizedBox(height: AppLayout.spaceXs),
      Text(name, style: theme.textTheme.titleMedium),
      Text(text, style: theme.textTheme.bodyLarge),
      for (final String example in examples)
        Text(
          example,
          textDirection: TextDirection.ltr,
          style: theme.textTheme.bodyLarge!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
    ];
  }
}
