import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/reads_events.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_notice.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_panel.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/more_less_game.dart';
import '../more_less_labels.dart';
import '../start_more_less.dart';
import '../state/more_less_providers.dart';
import '../widgets/more_less_board.dart';
import '../widgets/more_less_break.dart';
import '../widgets/more_less_end.dart';
import '../widgets/more_less_figure.dart';
import '../widgets/more_less_layout.dart';
import '../widgets/more_less_notice.dart';
import '../widgets/more_less_panel.dart';
import '../widgets/more_less_scene.dart';

/// A game from the invitation to its result. The server draws the questions and counts
/// the goals; the screen shows each answer before it goes on.
class MoreLessGameScreen extends ConsumerStatefulWidget {
  const MoreLessGameScreen({super.key, required this.gameId});

  final String gameId;

  @override
  ConsumerState<MoreLessGameScreen> createState() => _MoreLessGameScreenState();
}

class _MoreLessGameScreenState extends ConsumerState<MoreLessGameScreen> {
  MoreLessGame? _game;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isAsking = false;
  Timer? _next;
  Timer? _breakEnd;

  /// The questions whose answers were seen.
  int _shown = 0;

  /// The question whose pile grows, and whether it is whole.
  int? _revealing;
  bool _isGrown = false;

  /// Between two halves.
  bool _isBreak = false;

  bool _isCaptain = false;

  /// What the user said and the server does not have yet.
  MoreLessChoice? _sending;

  /// When the time of [_timedTurn] is up.
  DateTime? _turnEnd;
  int? _timedTurn;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _next?.cancel();
    _breakEnd?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    _next?.cancel();
    if (_isAsking) return;
    _isAsking = true;
    try {
      final game = await ref
          .read(moreLessRepositoryProvider)
          ?.fetch(widget.gameId);
      if (!mounted) return;
      _hasError = false;
      _isLoading = false;
      if (game != null) {
        _take(game);
      } else {
        // Called off or deleted.
        setState(() => _game = null);
      }
    } catch (error) {
      debugPrint('Loading a game of more or less failed: $error');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    } finally {
      _isAsking = false;
    }
    _plan();
  }

  /// What others do is asked for again and again.
  void _plan() {
    _next?.cancel();
    final game = _game;
    if (!mounted || game == null || game.isMachine || !game.isOpen) return;
    final end = _turnEnd;
    if (game.status == MoreLessStatus.lobby || game.isLive) {
      _next = Timer(const Duration(seconds: 1), _load);
    } else if (game.current case MoreLessTurn(
      isPaused: false,
    ) when end != null) {
      // Alone: only when the time is up.
      final left = end.difference(DateTime.now());
      _next = Timer(
        (left.isNegative ? Duration.zero : left) + const Duration(seconds: 1),
        _load,
      );
    } else if (game.me.status == MoreLessPlayerStatus.done) {
      _next = Timer(const Duration(seconds: 20), _load);
    }
  }

  void _take(MoreLessGame game) {
    final old = _game;
    // An answer that was overtaken by a later one.
    if (old != null &&
        (game.answered < old.answered || !old.isOpen && game.isOpen)) {
      return;
    }
    if (old != null &&
        (old.status != game.status || old.me.status != game.me.status)) {
      ref.invalidate(moreLessGamesProvider);
    }
    setState(() {
      _game = game;
      // What was answered before the page was opened, or while it slept, is not shown
      // again.
      if (old == null) {
        _shown = game.answered;
      } else if (_revealing == null && _shown < game.answered - 1) {
        _shown = game.answered - 1;
      }
      final current = game.current;
      if (current?.turn != old?.current?.turn) _isCaptain = false;
      if (current == null || current.isPaused) {
        _timedTurn = null;
        _turnEnd = null;
      } else if (current.timeLeft case final left?
          when _timedTurn != current.turn) {
        _timedTurn = current.turn;
        _turnEnd = DateTime.now().add(left);
      }
      _revealNext();
    });
  }

  void _revealNext() {
    final game = _game;
    if (game == null || _revealing != null || _shown >= game.answered) return;
    _revealing = _shown + 1;
    _isGrown = false;
  }

  Future<void> _onRevealed() async {
    final game = _game;
    final turn = _revealing;
    if (game == null || turn == null) return;
    final isBreak =
        game.current != null &&
        (turn == MoreLessGame.turnsPerHalf || turn == MoreLessGame.turns);
    // Whoever plays alone goes straight on to the next question.
    if (!isBreak && (game.current?.isPaused ?? false)) await _goOn();
    if (!mounted) return;
    setState(() {
      _shown = turn;
      _revealing = null;
      _isBreak = isBreak;
      _revealNext();
    });
    if (isBreak && game.isLive) {
      // Until the clock of the next question starts.
      final left = _turnEnd
          ?.subtract(MoreLessGame.questionTime)
          .difference(DateTime.now());
      _breakEnd = Timer(
        left == null || left.isNegative ? Duration.zero : left,
        () {
          if (mounted) setState(() => _isBreak = false);
        },
      );
    }
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  /// Asks for the next question; its time starts at once.
  Future<void> _goOn() async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isBusy = true);
    try {
      final reply = await ref
          .read(moreLessRepositoryProvider)!
          .goOn(widget.gameId);
      if (!mounted) return;
      if (reply case MoreLessAccepted(:final game?)) _take(game);
    } catch (error) {
      debugPrint('The next question did not come: $error');
      if (mounted) _say(loc.unknown_error_try_again);
    }
    if (!mounted) return;
    setState(() => _isBusy = false);
    _plan();
  }

  Future<void> _choose(int turn, MoreLessChoice choice) async {
    if (_sending != null) return;
    final loc = AppLocalizations.of(context)!;
    setState(() => _sending = choice);
    try {
      final reply = await ref
          .read(moreLessRepositoryProvider)!
          .choose(widget.gameId, turn, choice, isCaptain: _isCaptain);
      if (!mounted) return;
      if (reply case MoreLessAccepted(:final game?)) {
        _take(game);
      } else {
        // It ended in some other way: that is what is shown then.
        await _load();
      }
    } catch (error) {
      debugPrint('An answer was not sent: $error');
      if (mounted) _say(loc.unknown_error_try_again);
    }
    if (!mounted) return;
    setState(() => _sending = null);
    _plan();
  }

  Future<void> _answer({required bool isAccepted}) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isBusy = true);
    MoreLessReply? reply;
    try {
      reply = await ref
          .read(moreLessRepositoryProvider)
          ?.answer(widget.gameId, isAccepted: isAccepted);
    } catch (error) {
      debugPrint('Answering an invitation failed: $error');
    }
    if (!mounted) return;
    setState(() => _isBusy = false);
    ref.invalidate(moreLessGamesProvider);
    if (reply == null) return _say(loc.unknown_error_try_again);
    if (!isAccepted) return _leave();
    if (reply case MoreLessAccepted(:final game?)) {
      _take(game);
      _plan();
    } else {
      await _load();
    }
  }

  void _leave() => context.canPop() ? context.pop() : context.go('/play');

  void _toOptions() {
    final pages = GoRouter.of(
      context,
    ).routerDelegate.currentConfiguration.matches;
    // Usually it was opened from there.
    if (pages.length > 1 &&
        pages[pages.length - 2].matchedLocation == '/more-less') {
      context.pop();
    } else {
      context.pushReplacementNamed('moreLess');
    }
  }

  Future<void> _playAgain(List<FriendProfile> friends) async {
    setState(() => _isBusy = true);
    final game = await startMoreLess(context, ref, friends: friends);
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (game == null) return;
    context.pushReplacementNamed(
      'moreLessGame',
      pathParameters: {'gameId': game.id},
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final game = _game;
    final turn = _questionTurn;
    return ReadsEvents(
      isShown: (event) => event.moreLessId == widget.gameId,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            game == null || turn == null
                ? loc.more_less_title
                : loc.more_less_topic(
                    game.round(MoreLessGame.roundOf(turn))?.topic.code ?? '',
                  ),
          ),
          actions: [
            if (turn != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: Text(loc.more_less_half(MoreLessGame.roundOf(turn))),
                ),
              ),
          ],
        ),
        body: game != null
            ? _body(loc, game)
            : _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _hasError
            ? MessageView.error(
                text: loc.more_less_load_error,
                onRetry: () {
                  setState(() => _isLoading = true);
                  _load();
                },
              )
            : MessageView(
                text: loc.more_less_not_found,
                actionLabel: loc.more_less_other_opponent,
                onAction: _toOptions,
              ),
      ),
    );
  }

  /// The question on the screen, null when there is none.
  int? get _questionTurn {
    final current = _game?.current;
    if (_revealing case final turn?) return turn;
    return current == null || current.isPaused || _isBreak
        ? null
        : current.turn;
  }

  Widget _body(AppLocalizations loc, MoreLessGame game) {
    final me =
        ref.watch(profileProvider(null)).valueOrNull?.profile ??
        const FriendProfile(id: '', nickname: '');
    if (_questionTurn case final turn?) return _question(game, me, turn);
    final style = AppSkin.of(context).style;
    final others = game.others;
    final first = others.firstOrNull;
    Widget figures({
      MoreLessPose pose = MoreLessPose.idle,
      Widget? middle,
      FriendProfile? friend,
    }) => PenaltyFigures(
      colors: style.moreScene,
      left: MoreLessFigure(profile: me, pose: pose),
      right: friend == null
          ? const SizedBox.shrink()
          : MoreLessFigure(profile: friend),
      middle: middle,
    );
    final friend = first?.profile;
    switch (game.me.status) {
      case MoreLessPlayerStatus.declined || MoreLessPlayerStatus.missed:
        return MoreLessNotice(
          top: figures(friend: friend),
          title: loc.more_less_missed,
          text: loc.more_less_missed_text,
          actions: [(label: loc.more_less_title, onTap: _toOptions)],
        );
      case _ when game.status == MoreLessStatus.over:
        return MoreLessNotice(
          top: figures(friend: friend),
          title: loc.more_less_cancelled,
          text: loc.more_less_cancelled_text,
          actions: [
            (label: loc.more_less_other_opponent, onTap: _toOptions),
            (label: loc.more_less_back, onTap: () => context.go('/play')),
          ],
        );
      case _ when game.status == MoreLessStatus.finished:
        final friends = [for (final other in others) ?other.profile];
        return MoreLessEnd(
          me: me,
          game: game,
          onAgain: _isBusy ? null : () => _playAgain(friends),
          onOther: _toOptions,
        );
      case MoreLessPlayerStatus.invited:
        final host = game.players
            .where((player) => player.seat == 1)
            .firstOrNull
            ?.profile;
        final name = host?.nickname ?? loc.more_less_somebody;
        return MoreLessNotice(
          top: figures(friend: host ?? friend),
          title: loc.more_less_invited(name),
          text: game.status == MoreLessStatus.lobby
              ? loc.more_less_invited_live(name)
              : loc.more_less_invited_text,
          details: [if (others.length > 1) _Players(me: me, game: game)],
          actions: [
            (
              label: loc.more_less_accept,
              onTap: _isBusy ? null : () => _answer(isAccepted: true),
            ),
            (
              label: loc.more_less_decline,
              onTap: _isBusy ? null : () => _answer(isAccepted: false),
            ),
          ],
        );
      case MoreLessPlayerStatus.joined:
        return MoreLessNotice(
          top: figures(friend: friend),
          title: game.isCreator
              ? loc.more_less_lobby_title
              : loc.more_less_starts_soon,
          text: game.isCreator
              ? loc.more_less_lobby_text
              : loc.more_less_lobby_wait,
          isWaiting: true,
          details: [_Players(me: me, game: game)],
          actions: [
            if (game.isCreator)
              (
                label: loc.more_less_start,
                onTap: _isBusy ? null : () => _answer(isAccepted: true),
              ),
            (
              label: loc.more_less_cancel,
              onTap: _isBusy ? null : () => _answer(isAccepted: false),
            ),
          ],
        );
      case MoreLessPlayerStatus.done:
        final mine = game.goalsOf(game.me.seat, _shown) ?? 0;
        final hours = game.expiresAt.difference(DateTime.now()).inHours + 1;
        return MoreLessNotice(
          top: figures(
            pose: MoreLessPose.win,
            friend: friend,
            middle: MoreLessScore('$mine – ?'),
          ),
          title: loc.more_less_sent_title(mine),
          text: hours < 1
              ? loc.more_less_sent_soon
              : loc.more_less_sent_text(loc.more_less_sent_hours(hours)),
          details: [if (others.length > 1) _Players(me: me, game: game)],
          actions: [
            (
              label: loc.more_less_meanwhile,
              onTap: _isBusy ? null : () => _playAgain(const []),
            ),
            (label: loc.more_less_back, onTap: () => context.go('/play')),
          ],
        );
      case MoreLessPlayerStatus.playing:
        if (_isBreak) {
          return MoreLessBreak(
            me: me,
            game: game,
            shown: _shown,
            onNext: game.isLive
                ? null
                : () async {
                    if (_isBusy) return;
                    if (game.current?.isPaused ?? false) await _goOn();
                    if (mounted) setState(() => _isBreak = false);
                  },
          );
        }
        if (game.current?.isPaused ?? false) {
          return MoreLessNotice(
            top: figures(friend: friend),
            title: loc.more_less_ready,
            text: loc.more_less_ready_text(MoreLessGame.questionTime.inSeconds),
            actions: [
              (
                label: _shown == 0
                    ? loc.more_less_start
                    : loc.more_less_continue,
                onTap: _isBusy ? null : _goOn,
              ),
            ],
          );
        }
        return const Center(child: CircularProgressIndicator());
    }
  }

  Widget _question(MoreLessGame game, FriendProfile me, int turn) {
    final question = game.question(turn);
    if (question == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final isRevealing = _revealing == turn;
    final mine = game.answerOf(game.me.seat, turn);
    final sent = isRevealing ? mine?.choice : game.current?.myChoice;
    final choice = sent ?? _sending;
    final canChoose = !isRevealing && choice == null;
    final isCaptain = isRevealing
        ? mine?.isCaptain ?? false
        : _isCaptain || (game.current?.isCaptain ?? false);
    void choose(MoreLessChoice choice) {
      if (canChoose) _choose(turn, choice);
    }

    final board = MoreLessBoard(
      me: me,
      game: game,
      shown: _isGrown && isRevealing ? turn : _shown,
      turn: turn,
      isRevealed: _isGrown && isRevealing,
    );
    final scene = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!game.isMachine)
          PenaltyTimer(
            key: ValueKey(_timedTurn),
            end: canChoose ? _turnEnd : null,
          ),
        Flexible(
          child: MoreLessScene(
            me: me,
            turn: turn,
            question: question,
            choice: choice,
            isCaptain: isCaptain,
            isRevealing: isRevealing,
            isRight: mine?.isRight ?? false,
            onGrown: () => setState(() => _isGrown = true),
            onRevealed: _onRevealed,
          ),
        ),
      ],
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            choose(MoreLessChoice.more),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            choose(MoreLessChoice.less),
      },
      child: Focus(
        autofocus: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;
            final panel = MoreLessPanel(
              game: game,
              turn: turn,
              question: question,
              isCaptain: isCaptain,
              isGrown: isRevealing && _isGrown,
              isAnswered: !canChoose,
              onChosen: choose,
              onCaptain: (isOn) => setState(() => _isCaptain = isOn),
              isWide: isWide,
              isLow: !isWide && constraints.maxHeight < 680,
            );
            if (isWide) {
              return ListView(
                children: [
                  board,
                  Row(
                    children: [
                      Expanded(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: max(270, constraints.maxHeight - 84),
                          ),
                          child: scene,
                        ),
                      ),
                      SizedBox(width: 310, child: panel),
                    ],
                  ),
                ],
              );
            }
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: board),
                SliverLayoutBuilder(
                  builder: (context, sliver) => SliverToBoxAdapter(
                    child: MoreLessLayout(
                      height:
                          sliver.viewportMainAxisExtent -
                          sliver.precedingScrollExtent,
                      scene: scene,
                      panel: Center(
                        heightFactor: 1,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: MoreLessScene.maxWidth,
                          ),
                          child: panel,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Everybody who was invited, and where they are.
class _Players extends StatelessWidget {
  const _Players({required this.me, required this.game});

  final FriendProfile me;
  final MoreLessGame game;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final palette = AppSkin.of(context).palette;
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (final player in game.players)
            ListTile(
              leading: PenaltyFace(
                profile: player.isMe ? me : player.profile,
                size: 44,
              ),
              title: Text(loc.moreLessName(player)),
              subtitle: switch (player.status) {
                _ when player.isMe => null,
                MoreLessPlayerStatus.invited => Text(
                  player.isHere && game.status == MoreLessStatus.lobby
                      ? loc.more_less_lobby_waiting
                      : loc.more_less_lobby_later,
                ),
                MoreLessPlayerStatus.declined || MoreLessPlayerStatus.missed =>
                  Text(loc.more_less_lobby_declined),
                _ => null,
              },
              trailing: switch (player.status) {
                MoreLessPlayerStatus.joined ||
                MoreLessPlayerStatus.playing ||
                MoreLessPlayerStatus.done => Icon(
                  Icons.check_circle,
                  color: palette.success,
                  semanticLabel: loc.more_less_lobby_ready,
                ),
                _ => null,
              },
            ),
        ],
      ),
    );
  }
}
