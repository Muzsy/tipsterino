import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/task_card.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../data/daily_question_repository.dart';
import '../../domain/daily_question.dart';
import '../state/daily_question_providers.dart';
import 'answer_buttons.dart';

/// Today's question for the home screen. Hidden while the feature is off and
/// while there is nothing to show.
class DailyQuestionBlock extends ConsumerWidget {
  const DailyQuestionBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(dailyQuestionProvider);
    final board = state.valueOrNull;
    final hasError = state.hasError && !state.isLoading;
    if (!hasError && (board == null || board.isEmpty)) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(loc.question_title),
        if (hasError)
          LoadErrorCard(onRetry: () => ref.invalidate(dailyQuestionProvider))
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _Board(board!),
            ),
          ),
      ],
    );
  }
}

class _Board extends StatelessWidget {
  const _Board(this.board);

  final DailyQuestionBoard board;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final DailyQuestionBoard(:question, :previous, :streak, :friends) = board;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (question == null)
          Text(loc.question_none)
        else
          _Question(key: ValueKey(question.id), question, xp: board.xp),
        if (previous != null && previous.status != QuestionStatus.open)
          Text(
            loc.question_previous(
              loc.questionText(previous.kind),
              loc.questionResult(previous, board.xp),
            ),
            style: textTheme.bodySmall,
          ),
        if (streak > 0)
          Text(loc.question_streak(streak), style: textTheme.titleSmall),
        if (friends.isNotEmpty) ...[
          Text(loc.question_friends, style: textTheme.bodySmall),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final (:profile, :streak) in friends)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    ProfileAvatar(profile: profile, radius: 12),
                    Flexible(
                      child: Text(
                        loc.question_friend_streak(profile.nickname, streak),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Question extends ConsumerStatefulWidget {
  const _Question(this.question, {super.key, required this.xp});

  final DailyQuestion question;
  final int xp;

  @override
  ConsumerState<_Question> createState() => _QuestionState();
}

class _QuestionState extends ConsumerState<_Question> {
  /// The tapped answer, until the server has it.
  QuestionAnswer? _sending;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final question = widget.question;
    final isOpen = question.isOpenAt(now);
    final selected = _sending ?? question.myAnswer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                '${question.homeTeam} – ${question.awayTeam}',
                style: textTheme.bodySmall,
              ),
            ),
            if (isOpen)
              Text(
                loc.timeLeft(question.closesAt.difference(now)),
                style: textTheme.bodySmall,
              ),
          ],
        ),
        Text(loc.questionText(question.kind), style: textTheme.titleLarge),
        AnswerButtons(
          options: question.options,
          homeTeam: question.homeTeam,
          awayTeam: question.awayTeam,
          selected: selected,
          correct: question.correctAnswer,
          onSelected: isOpen && _sending == null ? _send : null,
        ),
        Text(
          question.status != QuestionStatus.open
              ? loc.questionResult(question, widget.xp)
              : !isOpen
              ? loc.question_waiting
              : selected == null
              ? loc.question_reward(widget.xp)
              : loc.question_can_change,
        ),
      ],
    );
  }

  Future<void> _send(QuestionAnswer answer) async {
    setState(() => _sending = answer);
    String? failure;
    try {
      await ref
          .read(dailyQuestionProvider.notifier)
          .answer(widget.question.id, answer);
      // Some tasks count the answers.
      ref.invalidate(taskBoardProvider);
    } on QuestionClosedException {
      if (!mounted) return;
      ref.invalidate(dailyQuestionProvider);
      failure = AppLocalizations.of(context)!.question_closed;
    } catch (_) {
      if (!mounted) return;
      failure = AppLocalizations.of(context)!.question_send_error;
    }
    if (!mounted) return;
    setState(() => _sending = null);
    if (failure == null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(failure)));
  }
}

extension DailyQuestionLabels on AppLocalizations {
  /// Of a question that is over.
  String questionResult(DailyQuestion question, int xp) {
    final correct = question.correctAnswer;
    if (correct == null) return question_void;
    if (correct == question.myAnswer) return question_right(xp);
    final answer = answerLabel(
      correct,
      homeTeam: question.homeTeam,
      awayTeam: question.awayTeam,
    );
    return question.myAnswer == null
        ? question_correct_answer(answer)
        : question_wrong(answer);
  }
}
