import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';

/// A question of the first run, with its buttons at the bottom.
class QuestionLayout extends StatelessWidget {
  /// Creates the layout.
  const QuestionLayout({
    required this.question,
    required this.hint,
    required this.children,
    this.buttons = const <Widget>[],
    super.key,
  });

  /// The question.
  final String question;

  /// What helps to answer it.
  final String hint;

  /// The answers.
  final List<Widget> children;

  /// The buttons, the main one first.
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) =>
        SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[_texts(context), ...children],
                ),
                Padding(
                  padding: const EdgeInsets.all(AppLayout.spaceLg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppLayout.spaceSm,
                    children: buttons,
                  ),
                ),
              ],
            ),
          ),
        ),
  );

  Widget _texts(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.spaceLg,
        AppLayout.spaceXl,
        AppLayout.spaceLg,
        AppLayout.spaceLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppLayout.spaceMd,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(question, style: theme.textTheme.headlineLarge),
          ),
          Text(
            hint,
            style: theme.textTheme.bodyLarge!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
