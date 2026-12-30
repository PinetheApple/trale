import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';

/// Shows [text] at the bottom of the screen instead of the last message.
///
/// The button [actionLabel] does what the message offers, such as undo.
void showAppMessage(
  BuildContext context, {
  required String text,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: AppMotion.message,
        // Screen readers need longer than any time that fits all.
        persist: onAction != null && MediaQuery.accessibleNavigationOf(context),
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppLayout.spaceLg,
          AppLayout.spaceXs,
          AppLayout.rowPadding,
          AppLayout.spaceXs,
        ),
        content: _MessageContent(
          text: text,
          actionLabel: actionLabel,
          onAction: onAction == null
              ? null
              : () {
                  messenger.hideCurrentSnackBar();
                  onAction();
                },
        ),
      ),
    );
}

class _MessageContent extends StatelessWidget {
  const _MessageContent({
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final bool isStacked =
        MediaQuery.textScalerOf(context).scale(1) >= AppLayout.stackedTextScale;
    final Widget? action = actionLabel == null ? null : _action(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppLayout.messageHeight - 2 * AppLayout.spaceXs,
      ),
      child: isStacked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(text),
                if (action != null)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: action,
                  ),
              ],
            )
          : Row(
              spacing: AppLayout.spaceMd,
              children: <Widget>[
                Expanded(child: Text(text)),
                ?action,
              ],
            ),
    );
  }

  Widget _action(BuildContext context) {
    final Color color = Theme.of(context).colorScheme.onInverseSurface;
    return TextButton(
      onPressed: onAction,
      child: Text(
        actionLabel!,
        style: Theme.of(context).textTheme.message.copyWith(
          color: color,
          fontWeight: appStrongWeight,
          decoration: TextDecoration.underline,
          decorationColor: color,
        ),
      ),
    );
  }
}
