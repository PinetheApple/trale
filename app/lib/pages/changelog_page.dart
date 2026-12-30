import 'package:material_ui/material_ui.dart';
import 'package:trale/core/changelog.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/list_rows.dart';

/// The changes of every version, the newest first.
class ChangelogPage extends StatelessWidget {
  /// Creates the page.
  const ChangelogPage({super.key});

  @override
  Widget build(BuildContext context) => AppPage(
    title: context.l10n.whatsNew,
    children: <Widget>[
      for (final ChangelogEntry entry in changelog.getReleasedEntries())
        _version(context, entry),
    ],
  );

  Widget _version(BuildContext context, ChangelogEntry entry) {
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime? date = entry.date;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GroupTitle(
          <String>[
            entry.version,
            if (date != null) DateWords.of(context).day(date),
          ].join(', '),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppLayout.spaceSm,
            children: <Widget>[
              if (entry.summary case final String summary
                  when summary.isNotEmpty)
                Text(summary, style: text.bodyLarge),
              for (final MapEntry<ChangelogSection, List<String>> section
                  in entry.sections.entries) ...<Widget>[
                Text(section.key.label, style: text.titleMedium),
                for (final String change in section.value)
                  _change(text, change),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _change(TextTheme text, String change) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppLayout.spaceSm,
    children: <Widget>[
      ExcludeSemantics(child: Text('•', style: text.bodyLarge)),
      Expanded(child: Text(change, style: text.bodyLarge)),
    ],
  );
}
