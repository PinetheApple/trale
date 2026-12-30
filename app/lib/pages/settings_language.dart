import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPUiStateExtension;
import 'package:trale/core/constants.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/language.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/choice_rows.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/open_link.dart';

/// Settings of the language.
class LanguageSettingsPage extends StatelessWidget {
  /// Creates the page.
  const LanguageSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return AppPage(
      title: l10n.language,
      children: <Widget>[
        RowGroup(
          children: <Widget>[
            for (final Language language in Language.supportedLanguages)
              RadioRow(
                title: language.languageLong(l10n.sameAsPhone),
                isSelected: language.compareTo(notifier.language),
                onTap: () => notifier.language = language,
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(AppLayout.spaceLg),
          child: ElevatedButton.icon(
            onPressed: () => openLink(context, translationUrl),
            icon: const Icon(PhosphorIconsBold.globe),
            label: Text(l10n.helpTranslate),
          ),
        ),
      ],
    );
  }
}
