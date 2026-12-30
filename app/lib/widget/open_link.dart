import 'package:material_ui/material_ui.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/widget/app_message.dart';
import 'package:url_launcher/url_launcher_string.dart';

/// Opens [url] in the browser, or shows it if there is none.
Future<void> openLink(BuildContext context, String url) async {
  final bool isOpen = await launchUrlString(
    url,
    mode: LaunchMode.externalApplication,
  ).onError((_, _) => false);
  if (!isOpen && context.mounted) {
    showAppMessage(context, text: context.l10n.linkNotOpened(url: url));
  }
}
