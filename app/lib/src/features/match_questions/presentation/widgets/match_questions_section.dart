import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/label_value_row.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/daily_question/domain/daily_question.dart';
import 'package:tipsterino/src/features/daily_question/presentation/widgets/answer_buttons.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/match_question.dart';
import '../state/match_questions_providers.dart';

/// The questions below the matches they are about. Each answer is saved at once.
class MatchQuestionsSection extends StatelessWidget {
  const MatchQuestionsSection({
    super.key,
    required this.questions,
    required this.matches,
    required this.now,
    required this.isOpen,
    required this.onAnswered,
    this.opponentName,
  });

  final List<MatchQuestion> questions;
  final Iterable<ChallengeMatch> matches;
  final DateTime now;

  /// Whether answers can still be given and changed.
  final bool isOpen;

  /// The questions have to be loaded again.
  final VoidCallback onAnswered;

  /// Null where nobody else's answer is shown.
  final String? opponentName;

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final byId = {for (final match in matches) match.fixtureId: match};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(loc.match_questions_title),
        if (isOpen)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(loc.match_questions_hint),
          ),
        for (final question in questions)
          if (byId[question.fixtureId] case final match?)
            _QuestionCard(
              key: ValueKey(question.id),
              question: question,
              match: match,
              isOpen: isOpen && question.status == QuestionStatus.open,
              onAnswered: onAnswered,
              // Their answer is hidden until the kickoff.
              opponentName: match.kickoffAt.isAfter(now) ? null : opponentName,
            ),
      ],
    );
  }
}

class _QuestionCard extends ConsumerStatefulWidget {
  const _QuestionCard({
    super.key,
    required this.question,
    required this.match,
    required this.isOpen,
    required this.onAnswered,
    required this.opponentName,
  });

  final MatchQuestion question;
  final ChallengeMatch match;
  final bool isOpen;
  final VoidCallback onAnswered;
  final String? opponentName;

  @override
  ConsumerState<_QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends ConsumerState<_QuestionCard> {
  /// The tapped answer, until the loaded question has it too.
  QuestionAnswer? _given;
  bool _isSending = false;

  @override
  void didUpdateWidget(_QuestionCard old) {
    super.didUpdateWidget(old);
    if (!_isSending && old.question != widget.question) _given = null;
  }

  Future<void> _send(QuestionAnswer answer) async {
    final loc = AppLocalizations.of(context)!;
    final previous = _given;
    setState(() {
      _given = answer;
      _isSending = true;
    });
    String? failure;
    try {
      final isSaved = await ref
          .read(matchQuestionsRepositoryProvider)!
          .answer(widget.question.id, answer);
      if (!isSaved) failure = loc.question_closed;
    } catch (error) {
      debugPrint('Answering a match question failed: $error');
      failure = loc.question_send_error;
    }
    if (!mounted) return;
    setState(() {
      _isSending = false;
      if (failure != null) _given = previous;
    });
    widget.onAnswered();
    if (failure == null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(failure)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final question = widget.question;
    final ChallengeMatch(:homeTeam, :awayTeam) = widget.match;
    final opponentName = widget.opponentName;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text('$homeTeam – $awayTeam', style: textTheme.bodySmall),
            Text(loc.questionText(question.kind), style: textTheme.titleMedium),
            AnswerButtons(
              options: question.options,
              homeTeam: homeTeam,
              awayTeam: awayTeam,
              selected: _given ?? question.myAnswer,
              correct: question.correctAnswer,
              onSelected: widget.isOpen && !_isSending ? _send : null,
            ),
            if (!widget.isOpen && opponentName != null)
              LabelValueRow(opponentName, switch (question.theirAnswer) {
                final answer? => loc.answerLabel(
                  answer,
                  homeTeam: homeTeam,
                  awayTeam: awayTeam,
                ),
                null => '–',
              }),
            if (widget.isOpen)
              Text(loc.match_questions_points(loc.odds(question.points)))
            else if (question.status == QuestionStatus.voided)
              Text(loc.question_void)
            else if (question.correctAnswer != null &&
                question.correctAnswer == question.myAnswer)
              Text(loc.match_questions_right(loc.odds(question.points))),
          ],
        ),
      ),
    );
  }
}
