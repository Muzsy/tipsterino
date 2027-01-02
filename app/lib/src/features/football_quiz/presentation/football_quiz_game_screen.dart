import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/domain/bet_slip.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/reads_events.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_figure.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_layout.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_notice.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_notice.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

import '../domain/football_quiz.dart';
import 'football_quiz_poster.dart';
import 'football_quiz_providers.dart';
import 'football_quiz_screen.dart';
import 'widgets/football_quiz_board.dart';
import 'widgets/football_quiz_end.dart';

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
  bool _isStarting = false;

  /// Number of questions whose outcomes have been shown on the scoreboard.
  int _shown = 0;

  /// Zero-based index of a just-answered question being revealed (machine mode).
  int? _revealing;

  /// Dramatic break screen between the 5th question and sudden death.
  bool _isSuddenBreak = false;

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
    final previous = _game;
    final answeredIndex = action == 'answer' ? previous?.answered : null;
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
        position: choice == null ? null : previous?.answered,
        choice: choice,
      );
      if (!mounted) return;
      if (previous?.status != next?.status ||
          previous?.me.status != next?.me.status) {
        ref.invalidate(footballQuizGamesProvider);
        if (next?.isMachine == true) {
          ref.invalidate(footballQuizOptionsProvider);
        }
      }
      setState(() {
        _game = next;
        _loaded = true;
        if (!background) _failed = false;
        if (next != null) {
          if (previous == null) {
            _shown = next.answered;
            _revealing = null;
          } else if (answeredIndex != null &&
              next.isMachine &&
              next.revealedTurns.length > answeredIndex) {
            _revealing = answeredIndex;
            _shown = answeredIndex + 1;
          } else if (_revealing == null) {
            _shown = next.answered;
          }
        }
      });
    } catch (_) {
      if (mounted && !background) setState(() => _failed = true);
    } finally {
      _loading = false;
      if (mounted && !background) setState(() => _submitting = false);
    }
  }

  void _advanceAfterReveal() {
    final game = _game;
    final revealed = _revealing;
    if (!mounted || game == null || revealed == null) return;
    final enteringSudden =
        revealed == FootballQuizGame.questionCount - 1 &&
        game.isOpen &&
        game.isSuddenDeath;
    setState(() {
      _revealing = null;
      _isSuddenBreak = enteringSudden;
    });
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  void _toOptions() {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final pages = router.routerDelegate.currentConfiguration.matches;
    if (pages.length > 1 &&
        pages[pages.length - 2].matchedLocation == '/football-quiz') {
      context.pop();
    } else {
      context.pushReplacementNamed('footballQuiz');
    }
  }

  Future<void> _playAgain({required bool machine}) async {
    final game = _game;
    if (game == null || _isStarting) return;
    final loc = AppLocalizations.of(context)!;
    setState(() => _isStarting = true);
    try {
      final repo = ref.read(footballQuizRepositoryProvider);
      final result = machine
          ? await repo?.startMachine(newRequestId())
          : await repo?.challenge(newRequestId(), [
              for (final other in game.others) other.profile.id,
            ]);
      if (!mounted) return;
      if (result?.id case final id?) {
        ref.invalidate(footballQuizGamesProvider);
        ref.invalidate(footballQuizOptionsProvider);
        context.pushReplacementNamed(
          'footballQuizGame',
          pathParameters: {'gameId': id},
        );
      } else {
        _say(switch (result?.reason) {
          'too_many_games' => loc.more_less_machine_used,
          'no_data' => loc.football_quiz_empty,
          'already_open' => loc.football_quiz_already_open,
          'declined_today' ||
          'not_friends' => loc.football_quiz_invite_unavailable,
          _ => loc.unknown_error_try_again,
        });
      }
    } catch (_) {
      if (mounted) _say(loc.unknown_error_try_again);
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final game = _game;
    final showQuestion =
        game != null &&
        (_revealing != null || (!_isSuddenBreak && game.question != null));
    final activeIndex = _revealing ?? (game?.answered ?? 0);
    return ReadsEvents(
      isShown: (event) => event.footballQuizId == widget.gameId,
      child: Scaffold(
        appBar: AppBar(
          title: Text(loc.football_quiz_title),
          actions: [
            if (showQuestion)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: Text(
                    activeIndex >= FootballQuizGame.questionCount
                        ? loc.more_less_half(3)
                        : '${activeIndex + 1}/${FootballQuizGame.questionCount}',
                  ),
                ),
              ),
          ],
        ),
        body: _body(context, loc, game),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    AppLocalizations loc,
    FootballQuizGame? game,
  ) {
    if (game == null) {
      if (_failed) {
        return MessageView.error(
          text: loc.more_less_load_error,
          onRetry: _load,
        );
      }
      if (!_loaded) return const Center(child: CircularProgressIndicator());
      return MessageView(
        text: loc.football_quiz_expired,
        actionLabel: loc.more_less_other_opponent,
        onAction: _toOptions,
      );
    }

    final me =
        ref.watch(profileProvider(null)).valueOrNull?.profile ??
        game.me.profile;

    // 1. Just-answered reveal step (machine mode)
    if (_revealing case final index? when index < game.revealedTurns.length) {
      return _questionView(
        context,
        loc,
        me,
        game,
        game.revealedTurns[index],
        index: index,
        isRevealed: true,
      );
    }

    // 2. Sudden-death break screen between Q5 and Q6
    if (_isSuddenBreak && game.isOpen && game.isSuddenDeath) {
      final score = game.tiedScore ?? game.myScoreUpTo(_shown);
      final style = AppSkin.of(context).style;
      return MoreLessNotice(
        top: PenaltyFigures(
          colors: style.cupScene,
          left: MoreLessFigure(profile: me, pose: MoreLessPose.idle),
          right: const MoreLessFigure(profile: null, pose: MoreLessPose.idle),
          middle: MoreLessScore(
            loc.penalty_score(score, score),
            label: loc.more_less_score_label(score, score),
          ),
        ),
        title: loc.more_less_next_extra,
        text: loc.football_quiz_sudden_death(score),
        actions: [
          (
            label: loc.more_less_go_extra,
            onTap: () => setState(() => _isSuddenBreak = false),
          ),
        ],
      );
    }

    // 3. Active question
    if (game.question case final question?) {
      return _questionView(
        context,
        loc,
        me,
        game,
        question,
        index: game.answered,
        isRevealed: false,
      );
    }

    // 4. Finished game -> celebratory end screen
    if (game.isFinished && game.me.score != null) {
      return FootballQuizEnd(
        me: me,
        game: game,
        onAgain: _isStarting ? null : () => _playAgain(machine: game.isMachine),
        onOther: _toOptions,
      );
    }

    final style = AppSkin.of(context).style;
    final firstOther = game.others.firstOrNull;
    final deadline = game.expiresAt.toLocal();
    final dates = MaterialLocalizations.of(context);

    // 5. Invitation screen
    if (game.isOpen && game.me.status == 'invited') {
      final host = game.host ?? firstOther;
      final hostName = host?.profile.nickname.isNotEmpty == true
          ? host!.profile.nickname
          : loc.more_less_somebody;
      return MoreLessNotice(
        top: PenaltyFigures(
          colors: style.cupScene,
          left: MoreLessFigure(profile: me),
          right: MoreLessFigure(
            profile: host?.isMachine == true ? null : host?.profile,
          ),
        ),
        title: loc.football_quiz_invited_by(hostName),
        text: loc.football_quiz_deadline(
          dates.formatMediumDate(deadline),
          dates.formatTimeOfDay(TimeOfDay.fromDateTime(deadline)),
        ),
        actions: [
          (
            label: loc.football_quiz_accept,
            onTap: _submitting ? null : () => _load(action: 'accept'),
          ),
          (
            label: loc.penalty_decline,
            onTap: _submitting ? null : () => _load(action: 'decline'),
          ),
        ],
      );
    }

    // 6. Waiting for friends after finishing
    if (game.isOpen && game.me.status == 'done') {
      final mine = game.me.score;
      return MoreLessNotice(
        top: PenaltyFigures(
          colors: style.cupScene,
          left: MoreLessFigure(profile: me, pose: MoreLessPose.win),
          right: firstOther == null
              ? const SizedBox.shrink()
              : MoreLessFigure(
                  profile: firstOther.isMachine ? null : firstOther.profile,
                ),
          middle: mine != null ? MoreLessScore('$mine – ?') : null,
        ),
        title: loc.football_quiz_waiting,
        text: loc.football_quiz_deadline(
          dates.formatMediumDate(deadline),
          dates.formatTimeOfDay(TimeOfDay.fromDateTime(deadline)),
        ),
        details: [
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (final player in game.players)
                  ListTile(
                    leading: PenaltyFace(
                      profile: player.isMachine ? null : player.profile,
                      size: 38,
                    ),
                    title: Text(
                      player.isMachine
                          ? loc.penalty_machine
                          : player.profile.nickname.isEmpty
                          ? loc.more_less_somebody
                          : player.profile.nickname,
                    ),
                    trailing: Text(switch (player.status) {
                      'done' => loc.football_quiz_player_done,
                      'playing' => loc.football_quiz_playing,
                      'declined' => loc.football_quiz_declined,
                      'missed' => loc.football_quiz_player_missed,
                      _ => loc.football_quiz_invited,
                    }),
                  ),
              ],
            ),
          ),
        ],
        actions: [
          (label: loc.more_less_back, onTap: () => context.go('/play')),
        ],
      );
    }

    // 7. Expired or declined
    return MoreLessNotice(
      top: PenaltyFigures(
        colors: style.lessScene,
        left: MoreLessFigure(profile: me, pose: MoreLessPose.idle),
        right: firstOther == null
            ? const SizedBox.shrink()
            : MoreLessFigure(
                profile: firstOther.isMachine ? null : firstOther.profile,
              ),
      ),
      title: loc.footballQuizStatus(game),
      actions: [(label: loc.more_less_other_opponent, onTap: _toOptions)],
    );
  }

  Widget _questionView(
    BuildContext context,
    AppLocalizations loc,
    FriendProfile me,
    FootballQuizGame game,
    FootballQuizQuestion question, {
    required int index,
    required bool isRevealed,
  }) {
    final skin = AppSkin.of(context);
    final isSudden = index >= FootballQuizGame.questionCount;
    final progress = isSudden
        ? loc.football_quiz_sudden_question(
            index - FootballQuizGame.questionCount + 1,
          )
        : loc.football_quiz_progress(
            index + 1,
            FootballQuizGame.questionCount,
          );
    final isRight =
        isRevealed &&
        question.choice != null &&
        question.choice == question.correct;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FootballQuizBoard(
          me: me,
          game: game,
          shown: _shown,
          activeIndex: index,
        ),
        if (_submitting) const LinearProgressIndicator(),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 700;
              final isLow = !isWide && constraints.maxHeight < 480;
              final sceneColors = isSudden
                  ? skin.style.penaltyScene
                  : skin.style.cupScene;
              final questionCard = ScenePanel(
                colors: sceneColors,
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isLow ? 12 : 18),
                    child: Builder(
                      builder: (context) => Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: isLow ? 4 : 10,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            spacing: 12,
                            children: [
                              Expanded(
                                child: Text(
                                  isSudden
                                      ? loc.football_quiz_sudden_death(
                                          game.tiedScore ??
                                              game.myScoreUpTo(_shown),
                                        )
                                      : progress,
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                              ),
                              if (!isLow)
                                SizedBox(
                                  width: isWide ? 88 : 68,
                                  height: isWide ? 72 : 56,
                                  child: FootballQuizArtwork(
                                    borderColor: sceneColors.text,
                                  ),
                                ),
                            ],
                          ),
                          Text(
                            question.prompt,
                            style: isLow
                                ? Theme.of(context).textTheme.titleMedium
                                : Theme.of(context).textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );

              final mainCard = isRevealed
                  ? _solutionCard(
                      context,
                      loc,
                      game: game,
                      question: question,
                      isRight: isRight,
                      isLow: isLow,
                      index: index,
                    )
                  : questionCard;

              final optionItems = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: isLow ? 6 : 10,
                children: [
                  if (_failed)
                    MessageView.error(
                      text: loc.unknown_error_try_again,
                      onRetry: _load,
                    ),
                  for (final (optionIndex, option) in question.options.indexed)
                    _optionButton(
                      context,
                      loc,
                      question: question,
                      optionIndex: optionIndex,
                      option: option,
                      isRevealed: isRevealed,
                      isLow: isLow,
                    ),
                ],
              );

              if (isWide) {
                final cardHeight = (constraints.maxHeight - 48)
                    .clamp(280.0, 380.0)
                    .toDouble();
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        spacing: 16,
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: cardHeight,
                              child: mainCard,
                            ),
                          ),
                          SizedBox(width: 300, child: optionItems),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final topCard = Padding(
                padding: EdgeInsets.fromLTRB(
                  14,
                  isLow ? 8 : 12,
                  14,
                  isLow ? 6 : 10,
                ),
                child: mainCard,
              );

              final optionsPanel = Padding(
                padding: EdgeInsets.fromLTRB(14, 0, 14, isLow ? 8 : 14),
                child: optionItems,
              );

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: SingleChildScrollView(
                    child: MoreLessLayout(
                      height: constraints.maxHeight,
                      minScene: isLow ? 120 : 160,
                      scene: topCard,
                      panel: optionsPanel,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _solutionCard(
    BuildContext context,
    AppLocalizations loc, {
    required FootballQuizGame game,
    required FootballQuizQuestion question,
    required bool isRight,
    required bool isLow,
    required int index,
  }) {
    final palette = AppSkin.of(context).palette;
    final textTheme = Theme.of(context).textTheme;
    final accent = isRight ? palette.success : palette.error;
    final nextLabel = game.isFinished
        ? loc.football_quiz_see_result
        : loc.football_quiz_next_question;
    return Card(
      key: ValueKey(('solution', index)),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: palette.tint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          AppSkin.of(context).style.cardRadius,
        ),
        side: BorderSide(color: accent, width: 2),
      ),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  isLow ? 12 : 16,
                  isLow ? 10 : 14,
                  isLow ? 12 : 16,
                  isLow ? 4 : 8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: isLow ? 4 : 8,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Icon(
                          isRight ? Icons.check_circle : Icons.cancel_outlined,
                          color: accent,
                        ),
                        Expanded(
                          child: Text(
                            isRight
                                ? loc.football_quiz_right
                                : loc.football_quiz_wrong,
                            style: textTheme.titleMedium?.copyWith(
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (question.explanation case final explanation?)
                      Text(
                        explanation,
                        style: isLow
                            ? textTheme.bodyMedium
                            : textTheme.bodyLarge,
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              isLow ? 12 : 16,
              0,
              isLow ? 12 : 14,
              isLow ? 8 : 12,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: Size(0, isLow ? 38 : 42),
                  padding: EdgeInsets.symmetric(
                    horizontal: isLow ? 14 : 18,
                    vertical: isLow ? 6 : 10,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: _advanceAfterReveal,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward, size: 18),
                label: Text(nextLabel),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _optionButton(
    BuildContext context,
    AppLocalizations loc, {
    required FootballQuizQuestion question,
    required int optionIndex,
    required String option,
    required bool isRevealed,
    required bool isLow,
  }) {
    final palette = AppSkin.of(context).palette;
    final isCorrect = isRevealed && question.correct == optionIndex;
    final isMyPick = isRevealed && question.choice == optionIndex;
    final isMachinePick = isRevealed && question.machineChoice == optionIndex;
    final isMyWrong = isMyPick && !isCorrect;

    final Color? borderColor = isCorrect
        ? palette.success
        : isMyWrong
        ? palette.error
        : null;
    final Color? bgColor = isCorrect
        ? palette.success.withValues(alpha: 0.14)
        : isMyWrong
        ? palette.error.withValues(alpha: 0.14)
        : null;

    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        alignment: AlignmentDirectional.centerStart,
        minimumSize: Size.fromHeight(isLow ? 44 : 48),
        padding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: isLow ? 8 : 11,
        ),
        backgroundColor: bgColor,
        side: borderColor != null
            ? BorderSide(color: borderColor, width: 2)
            : null,
      ),
      onPressed: _submitting || isRevealed
          ? null
          : () => _load(action: 'answer', choice: optionIndex),
      child: Row(
        spacing: 8,
        children: [
          if (isCorrect)
            Icon(Icons.check_circle, size: 20, color: palette.success)
          else if (isMyWrong)
            Icon(Icons.cancel_outlined, size: 20, color: palette.error),
          Expanded(
            child: Text(
              option,
              style: isRevealed
                  ? Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: palette.ink)
                  : null,
            ),
          ),
          if (isMachinePick)
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                const PenaltyFace(profile: null, size: 22),
                Text(
                  loc.penalty_machine,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: palette.muted),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
