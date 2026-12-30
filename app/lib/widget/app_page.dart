import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_header.dart';

/// Opens [page] on top of the current one.
Future<void> openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// Icons of the status bar that show on a page without an app bar.
SystemUiOverlayStyle overlayStyleOf(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light
    ? SystemUiOverlayStyle.dark
    : SystemUiOverlayStyle.light;

/// A page below the main ones: its title and one column that scrolls.
class AppPage extends StatelessWidget {
  /// Creates the page.
  const AppPage({
    required this.title,
    required this.children,
    this.slivers = const <Widget>[],
    this.actions = const <Widget>[],
    this.pinned,
    this.isClosed = false,
    super.key,
  });

  /// Title of the page.
  final String title;

  /// Buttons beside the title.
  final List<Widget> actions;

  /// What stays in view while [children] scroll.
  final Widget? pinned;

  /// Whether the page is closed instead of left with a back button.
  final bool isClosed;

  /// The content from top to bottom.
  final List<Widget> children;

  /// What follows, built only where it is in view.
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: overlayStyleOf(context),
    child: Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppHeader(
                  title: title,
                  onBack: Navigator.of(context).canPop()
                      ? () => Navigator.of(context).maybePop()
                      : null,
                  isClosed: isClosed,
                  actions: actions,
                ),
                ?pinned,
                Expanded(
                  child: CustomScrollView(
                    slivers: <Widget>[
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                      ...slivers,
                      const SliverPadding(
                        padding: EdgeInsets.only(bottom: AppLayout.spaceXl),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
