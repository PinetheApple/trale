import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';
import 'package:trale/widget/app_page.dart';
import 'package:trale/widget/list_rows.dart';
import 'package:trale/widget/open_link.dart';

/// Frequent questions, whose answers open below them.
class FaqPage extends StatelessWidget {
  /// Creates the page.
  const FaqPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppPage(
      title: l10n.questionsAndAnswers,
      children: <Widget>[
        RowGroup(
          children: <Widget>[
            _Question(
              question: l10n.faqTrendQuestion,
              answer: '${l10n.trendExplanation} ${l10n.trendLagLosing}',
            ),
            _Question(
              question: l10n.faqTargetQuestion,
              answer: l10n.faqTargetAnswer,
            ),
            _Question(
              question: l10n.faqMissingQuestion,
              answer: l10n.faqMissingAnswer,
            ),
            _Question(question: l10n.faqIconQuestion, answer: l10n.faq_a3),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(AppLayout.spaceLg),
          child: ElevatedButton.icon(
            onPressed: () => openLink(context, '$repositoryUrl/issues'),
            icon: const Icon(PhosphorIconsBold.githubLogo),
            label: Text(l10n.openIssueOnGithub),
          ),
        ),
      ],
    );
  }
}

class _Question extends StatefulWidget {
  const _Question({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  State<_Question> createState() => _QuestionState();
}

class _QuestionState extends State<_Question> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      expanded: _isOpen,
      child: InkWell(
        onTap: () => setState(() => _isOpen = !_isOpen),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppLayout.rowHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppLayout.spaceLg,
            vertical: AppLayout.spaceMd,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppLayout.spaceXs,
            children: <Widget>[
              Row(
                spacing: AppLayout.spaceMd,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      widget.question,
                      style: _isOpen ? text.titleMedium : text.rowTitle,
                    ),
                  ),
                  Icon(
                    _isOpen
                        ? PhosphorIconsRegular.caretUp
                        : PhosphorIconsRegular.caretDown,
                    size: AppLayout.chevronSize,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              if (_isOpen) Text(widget.answer, style: text.bodyLarge),
            ],
          ),
        ),
      ),
    );
  }
}
