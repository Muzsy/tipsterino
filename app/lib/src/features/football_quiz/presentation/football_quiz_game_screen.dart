import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/reads_events.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/features/shop/domain/shop.dart';
import 'package:tipsterino/src/features/shop/presentation/widgets/game_reward.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

import '../domain/football_quiz.dart';
import 'football_quiz_poster.dart';
import 'football_quiz_providers.dart';
import 'football_quiz_screen.dart';

class FootballQuizGameScreen extends ConsumerStatefulWidget {
  const FootballQuizGameScreen({super.key, required this.gameId});

  final String gameId;

  @override
  ConsumerState<FootballQuizGameScreen> createState() =>
      _FootballQuizGameScreenState();
}

class _FootballQuizGameScreenState
    extends ConsumerState<FootballQuizGameScreen> {
  FootballQuizGame? _game;
  Timer? _timer;
  String? _language;
  bool _loading = false;
  bool _submitting = false;
  bool _failed = false;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (_language == language) return;
    _language = language;
    _load();
    _timer ??= Timer.periodic(const Duration(seconds: 4), (_) {
      if (ModalRoute.isCurrentOf(context) == true &&
          _game?.isOpen == true &&
          _game?.me.status == 'done') {
        _load(background: true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({
    String action = 'read',
    int? choice,
    bool background = false,
  }) async {
    if (_loading) return;
    _loading = true;
    if (!background) {
      setState(() {
        _submitting = true;
        _failed = false;
      });
    }
    try {
      final repository = ref.read(footballQuizRepositoryProvider);
      if (repository == null) throw StateError('Quiz repository unavailable');
      final next = await repository.play(
        gameId: widget.gameId,
        language: _language!,
        action: action,
        position: choice == null ? null : _game?.answered,
        choice: choice,
      );
      if (!mounted) return;
      if (_game?.status != next?.status ||
          _game?.me.status != next?.me.status) {
        ref.invalidate(footballQuizGamesProvider);
        if (next?.isMachine == true) {
          ref.invalidate(footballQuizOptionsProvider);
        }
      }
      setState(() {
        _game = next;
        _loaded = true;
        if (!background) _failed = false;
      });
    } catch (_) {
      if (mounted && !background) setState(() => _failed = true);
    } finally {
      _loading = false;
      if (mounted && !background) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final game = _game;
    return ReadsEvents(
      isShown: (event) => event.footballQuizId == widget.gameId,
      child: Scaffold(
        appBar: AppBar(title: Text(loc.football_quiz_title)),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              key: ValueKey((game?.answered, game?.status)),
              padding: const EdgeInsets.all(16),
              children: [
                if (game?.question == null)
                  const FootballQuizPoster(isFlat: true),
                if (_submitting) const LinearProgressIndicator(),
                if (_failed) LoadErrorCard(onRetry: _load),
                if (game != null)
                  if (game.question case final question?)
                    _question(context, loc, game, question)
                  else
                    ..._gameDetails(context, loc, game)
                else if (_loaded)
                  Text(loc.football_quiz_expired),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _question(
    BuildContext context,
    AppLocalizations loc,
    FootballQuizGame game,
    FootballQuizQuestion question,
  ) {
    final isSudden = game.isSuddenDeath;
    final progress = isSudden
        ? loc.football_quiz_sudden_question(
            game.answered - FootballQuizGame.questionCount + 1,
          )
        : loc.football_quiz_progress(
            game.answered + 1,
            FootballQuizGame.questionCount,
          );
    final skin = AppSkin.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        LinearProgressIndicator(
          value: isSudden ? 1 : game.answered / FootballQuizGame.questionCount,
          semanticsLabel: progress,
        ),
        if (isSudden)
          Card(
            color: skin.palette.tint,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                spacing: 8,
                children: [
                  const Icon(Icons.bolt),
                  Expanded(
                    child: Text(
                      loc.football_quiz_sudden_death(game.tiedScore ?? 0),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ScenePanel(
          colors: isSudden ? skin.style.penaltyScene : skin.style.cupScene,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Builder(
              builder: (context) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Text(progress),
                  Text(
                    question.prompt,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
        for (final (index, option) in question.options.indexed)
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              alignment: AlignmentDirectional.centerStart,
              minimumSize: const Size.fromHeight(48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            onPressed: _submitting
                ? null
                : () => _load(action: 'answer', choice: index),
            child: Text(option),
          ),
      ],
    );
  }

  List<Widget> _gameDetails(
    BuildContext context,
    AppLocalizations loc,
    FootballQuizGame game,
  ) {
    final theme = Theme.of(context);
    final deadline = game.expiresAt.toLocal();
    final dates = MaterialLocalizations.of(context);
    return [
      const SizedBox(height: 12),
      Text(loc.footballQuizStatus(game), style: theme.textTheme.headlineSmall),
      if (game.isOpen && game.me.status != 'declined') ...[
        if (game.me.status == 'invited')
          if (game.host case final host?)
            Text(loc.football_quiz_invited_by(host.profile.nickname)),
        Text(
          loc.football_quiz_deadline(
            dates.formatMediumDate(deadline),
            dates.formatTimeOfDay(TimeOfDay.fromDateTime(deadline)),
          ),
        ),
        if (game.me.status == 'invited')
          Wrap(
            spacing: 8,
            children: [
              FilledButton(
                onPressed: _submitting ? null : () => _load(action: 'accept'),
                child: Text(loc.football_quiz_accept),
              ),
              OutlinedButton(
                onPressed: _submitting ? null : () => _load(action: 'decline'),
                child: Text(loc.penalty_decline),
              ),
            ],
          ),
      ],
      for (final player in game.players)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: PenaltyFace(
            profile: player.isMachine ? null : player.profile,
            size: 40,
          ),
          title: Text(
            player.isMachine
                ? loc.penalty_machine
                : player.profile.nickname.isEmpty
                ? loc.more_less_somebody
                : player.profile.nickname,
          ),
          trailing: player.score != null
              ? Text(
                  '${player.score}/${game.totalQuestions}',
                  style: theme.textTheme.titleMedium,
                )
              : Text(switch (player.status) {
                  'done' => loc.football_quiz_player_done,
                  'playing' => loc.football_quiz_playing,
                  'declined' => loc.football_quiz_declined,
                  'missed' => loc.football_quiz_player_missed,
                  _ => loc.football_quiz_invited,
                }),
        ),
      if (game.me.xp > 0)
        Text('+${game.me.xp} XP', style: theme.textTheme.titleMedium),
      if (game.isFinished && game.me.score != null)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: GameReward(game: RewardedGame.footballQuiz, id: game.id),
        ),
      for (final (index, question) in game.review.indexed)
        Card(
          child: ExpansionTile(
            title: Text(
              index < FootballQuizGame.questionCount
                  ? loc.football_quiz_progress(
                      index + 1,
                      FootballQuizGame.questionCount,
                    )
                  : loc.football_quiz_sudden_question(
                      index - FootballQuizGame.questionCount + 1,
                    ),
            ),
            subtitle: Text(question.prompt),
            leading: Icon(
              question.choice == question.correct
                  ? Icons.check_circle_outline
                  : Icons.cancel_outlined,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (question.correct case final correct?)
                Text(
                  loc.football_quiz_correct_option(question.options[correct]),
                ),
              if (question.choice case final choice?
                  when choice != question.correct)
                Text(loc.football_quiz_your_option(question.options[choice])),
              if (question.machineChoice case final machineChoice?
                  when machineChoice >= 0 &&
                      machineChoice < question.options.length)
                Text(
                  loc.football_quiz_machine_option(
                    question.options[machineChoice],
                  ),
                ),
              if (question.explanation case final explanation?)
                Text(explanation),
            ],
          ),
        ),
    ];
  }
}
