import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart' show QPThirdPartyLicence;
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/licences.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/open_link.dart';

/// What the app is built with, and the licences of it.
class LicencesPage extends StatelessWidget {
  /// Creates the page.
  const LicencesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppPage(
      title: l10n.librariesAndFonts,
      children: <Widget>[
        _group(context, l10n.fontsAndIcons, fontLicences),
        _group(context, l10n.libraries, packageLicences),
      ],
    );
  }

  Widget _group(
    BuildContext context,
    String title,
    List<QPThirdPartyLicence> licences,
  ) => RowGroup(
    title: title,
    children: <Widget>[
      for (final QPThirdPartyLicence licence in licences)
        AppListRow(
          title: licence.name,
          subtitle: context.l10n.licenceLine(
            licence: licence.licence,
            years: licence.years,
            author: licence.author,
          ),
          onTap: () => openLink(context, licence.url),
          showChevron: true,
        ),
    ],
  );
}
