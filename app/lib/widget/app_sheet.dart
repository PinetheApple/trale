import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/theme/app_layout.dart';

/// Opens a sheet from the bottom, usually an [AppSheet].
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  sheetAnimationStyle: AnimationStyle(
    duration: motionDuration(context, AppMotion.sheetOpen),
    reverseDuration: motionDuration(context, AppMotion.sheetClose),
  ),
  builder: builder,
);

/// Content of a sheet: handle, [title], close button and [child].
class AppSheet extends StatelessWidget {
  /// Creates the content.
  const AppSheet({required this.title, required this.child, super.key});

  /// Title of the sheet.
  final String title;

  /// Everything below the title, which brings its own side margins.
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      // Keeps the content above the keyboard.
      padding: EdgeInsets.only(
        bottom: AppLayout.spaceLg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const _Handle(),
          _header(context),
          Flexible(child: SingleChildScrollView(child: child)),
        ],
      ),
    ),
  );

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(
      start: AppLayout.spaceLg,
      end: AppLayout.spaceSm,
      bottom: AppLayout.spaceXs,
    ),
    child: Row(
      children: <Widget>[
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          color: Theme.of(context).colorScheme.onSurface,
          icon: const Icon(PhosphorIconsRegular.x),
        ),
      ],
    ),
  );
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: AppLayout.spaceMd,
      bottom: AppLayout.spaceXs,
    ),
    child: Center(
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: Theme.of(context).colorScheme.outline,
          shape: const StadiumBorder(),
        ),
        child: SizedBox.fromSize(size: AppLayout.sheetHandle),
      ),
    ),
  );
}
