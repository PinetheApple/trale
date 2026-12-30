import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/pages/changelog_page.dart';
import 'package:trale/pages/licences_page.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/open_link.dart';

/// What the app is, and where to learn more about it.
class AboutPage extends StatelessWidget {
  /// Creates the page.
  const AboutPage({super.key});

  static const String _licence = 'GNU AGPLv3+';

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppPage(
      title: l10n.aboutApp,
      children: <Widget>[
        _header(context),
        GroupNote(l10n.aboutFork),
        RowGroup(
          children: <Widget>[
            FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (_, AsyncSnapshot<PackageInfo> info) => AppListRow(
                title: l10n.whatsNew,
                value: info.data?.version,
                onTap: () => openPage(context, const ChangelogPage()),
                showChevron: true,
              ),
            ),
            _linkRow(context, l10n.sourceCodeRow, repositoryUrl),
            _linkRow(
              context,
              l10n.licenceRow,
              '$repositoryUrl/blob/main/LICENSE',
              value: _licence,
            ),
            AppListRow(
              title: l10n.librariesAndFonts,
              onTap: () => openPage(context, const LicencesPage()),
              showChevron: true,
            ),
            _linkRow(context, l10n.privacyPolicy, privacyPolicyUrl),
            _linkRow(context, l10n.helpTranslate, translationUrl),
          ],
        ),
      ],
    );
  }

  Widget _header(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(AppLayout.spaceLg),
      child: Row(
        spacing: AppLayout.spaceLg,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppLayout.profileRadius),
            // The icon is drawn in dark colours.
            child: ColoredBox(
              color: colors.brightness == Brightness.dark
                  ? colors.onSurface
                  : colors.surface,
              child: SvgPicture.asset(
                'assets/trale_icon.svg',
                width: AppLayout.appIconSize,
                height: AppLayout.appIconSize,
                excludeFromSemantics: true,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(context.l10n.trale, style: text.titleLarge),
                Text(context.l10n.appTagline, style: text.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _linkRow(
    BuildContext context,
    String title,
    String url, {
    String? value,
  }) => AppListRow(
    title: title,
    value: value,
    onTap: () => openLink(context, url),
    showChevron: true,
  );
}
