import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

import '../domain/football_quiz.dart';
import 'football_quiz_poster.dart';
import 'football_quiz_providers.dart';

class FootballQuizScreen extends ConsumerStatefulWidget {
  const FootballQuizScreen({super.key});

  @override
  ConsumerState<FootballQuizScreen> createState() => _FootballQuizScreenState();
}

class _FootballQuizScreenState extends ConsumerState<FootballQuizScreen> {
  FootballQuizRound? _round;
  FootballQuizAnswer? _answer;
  String? _language;
  bool _busy = false;
  bool _failed = false;
  int _position = 0;
  int _score = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_language == null) {
      _language = Localizations.localeOf(context).languageCode;
      _start();
    }
  }

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final repository = ref.read(footballQuizRepositoryProvider)!;
      final round = await repository.start(_language!);
      if (!mounted) return;
      setState(() {
        _round = round;
        _answer = null;
        _position = round?.answered ?? 0;
        _score = round?.score ?? 0;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choose(int choice) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final answer = await ref
          .read(footballQuizRepositoryProvider)!
          .answer(
            roundId: _round!.id,
            position: _position,
            choice: choice,
            language: _language!,
          );
      if (!mounted) return;
      setState(() {
        _answer = answer;
        _score = answer.score;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _next() {
    setState(() {
      _position++;
      _answer = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final round = _round;
    final finished = round != null && _position == round.questions.length;
    return Scaffold(
      appBar: AppBar(title: Text(loc.football_quiz_title)),
      bottomNavigationBar: round != null && _answer != null
          ? SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Align(
                alignment: Alignment.center,
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 588),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _next,
                      child: Text(
                        _position + 1 == round.questions.length
                            ? loc.football_quiz_result
                            : loc.football_quiz_next,
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            key: ValueKey(_position),
            padding: const EdgeInsets.all(16),
            children: [
              if (round == null || finished)
                const FootballQuizPoster(isFlat: true),
              if (round == null)
                if (_busy)
                  const Center(child: CircularProgressIndicator())
                else if (_failed)
                  LoadErrorCard(onRetry: _start)
                else ...[
                  Text(loc.football_quiz_empty),
                  TextButton(onPressed: _start, child: Text(loc.common_retry)),
                ]
              else if (finished) ...[
                const SizedBox(height: 12),
                Text(
                  loc.football_quiz_score(_score, round.questions.length),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy ? null : _start,
                  child: Text(loc.football_quiz_again),
                ),
                if (_failed) LoadErrorCard(onRetry: _start),
              ] else
                _question(context, loc, round),
            ],
          ),
        ),
      ),
    );
  }

  Widget _question(
    BuildContext context,
    AppLocalizations loc,
    FootballQuizRound round,
  ) {
    final question = round.questions[_position];
    final answer = _answer;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = loc.football_quiz_progress(
      _position + 1,
      round.questions.length,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        LinearProgressIndicator(
          value:
              (_position + (answer == null ? 0 : 1)) / round.questions.length,
          semanticsLabel: progress,
        ),
        ScenePanel(
          colors: AppSkin.of(context).style.cupScene,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(progress),
                Builder(
                  builder: (context) => Text(
                    question.prompt,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final (index, option) in question.options.indexed)
          if (answer == null)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                alignment: AlignmentDirectional.centerStart,
                minimumSize: const Size.fromHeight(48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onPressed: _busy ? null : () => _choose(index),
              child: Text(option),
            )
          else if (index == answer.correct || index == answer.choice)
            Card(
              color: index == answer.correct
                  ? colors.primaryContainer
                  : colors.errorContainer,
              child: ListTile(
                title: Text(
                  option,
                  style: TextStyle(
                    color: index == answer.correct
                        ? colors.onPrimaryContainer
                        : colors.onErrorContainer,
                  ),
                ),
                trailing: index == answer.correct
                    ? Icon(
                        Icons.check_circle_outline,
                        color: colors.onPrimaryContainer,
                      )
                    : Icon(
                        Icons.cancel_outlined,
                        color: colors.onErrorContainer,
                      ),
              ),
            ),
        if (_busy) const LinearProgressIndicator(),
        if (_failed) Text(loc.football_quiz_answer_error),
        if (answer != null) ...[
          Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  answer.isCorrect
                      ? loc.football_quiz_correct
                      : loc.football_quiz_incorrect,
                  style: theme.textTheme.titleMedium,
                ),
                Text(answer.explanation),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
