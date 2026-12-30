import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/l10n_extension.dart';

/// Trale language settings page.
///
/// Thin wrapper around [QPLanguageSettingsPage] that supplies the strings and
/// the app name.
class LanguageSettingsPage extends StatelessWidget {
  /// Constructor.
  const LanguageSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return QPLanguageSettingsPage(
      strings: qpStringsFromL10n(context.l10n),
      appName: context.l10n.trale,
    );
  }
}
