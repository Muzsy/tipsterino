import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/reads_events.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';

import '../../domain/penalty_duel.dart';
import '../penalty_labels.dart';
import '../start_penalty.dart';
import '../state/penalty_providers.dart';
import '../widgets/penalty_board.dart';
import '../widgets/penalty_end.dart';
import '../widgets/penalty_notice.dart';
import '../widgets/penalty_panel.dart';
import '../widgets/penalty_scene.dart';

/// A penalty duel from the invitation to its result. The server decides every kick;
/// the screen shows them one after the other, and asks for the next one after that.
class PenaltyDuelScreen extends ConsumerStatefulWidget {
  const PenaltyDuelScreen({super.key, required this.duelId});

  final String duelId;

  @override
  ConsumerState<PenaltyDuelScreen> createState() => _PenaltyDuelScreenState();
}

class _PenaltyDuelScreenState extends ConsumerState<PenaltyDuelScreen> {
  /// How often a live one is asked for.
  static const _livePause = Duration(seconds: 1);

  PenaltyDuel? _duel;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isAsking = false;
  Timer? _next;

  /// The kicks that are already on the board.
  int _shown = 0;

  /// The one that is flying.
  PenaltyKick? _kick;
  bool _isReplay = false;

  /// What the user chose and the server does not have yet.
  bool _isChoosing = false;
  PenaltyDirection? _hint;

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
    super.dispose();
  }

  Future<void> _load() async {
    _next?.cancel();
    if (_isAsking) return;
    _isAsking = true;
    try {
      final duel = await ref
          .read(penaltyRepositoryProvider)
          ?.fetch(widget.duelId);
      if (!mounted) return;
      _hasError = false;
      _isLoading = false;
      if (duel != null) {
        _take(duel);
      } else {
        // Called off or deleted.
        setState(() => _duel = null);
      }
    } catch (error) {
      debugPrint('Loading a penalty duel failed: $error');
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

  /// A live one goes on without the user, so it is asked for again and again.
  void _plan() {
    _next?.cancel();
    final duel = _duel;
    if (!mounted || duel == null) return;
    if (duel.mode == PenaltyMode.live && duel.isOpen) {
      _next = Timer(_livePause, _load);
    }
  }

  void _take(PenaltyDuel duel) {
    final old = _duel;
    // An answer that was overtaken by a later one.
    if (old != null &&
        (duel.kicks.length < old.kicks.length || !old.isOpen && duel.isOpen)) {
      return;
    }
    if (old != null && old.status != duel.status) {
      ref.invalidate(penaltyDuelsProvider);
    }
    final current = duel.current;
    setState(() {
      _duel = duel;
      if (old == null) {
        // What was played before the page was opened is not played again.
        _shown = duel.kicks.length;
      }
      if (current?.turn != old?.current?.turn) _hint = null;
      if (current == null) {
        _timedTurn = null;
      } else if (current.timeLeft case final left?
          when duel.status == PenaltyStatus.playing &&
              _timedTurn != current.turn) {
        _timedTurn = current.turn;
        _turnEnd = DateTime.now().add(left);
      }
      _playNext();
    });
  }

  /// Lets the next kick fly that the user has not seen.
  void _playNext() {
    final kicks = _duel?.kicks ?? const [];
    if (_kick == null && _shown < kicks.length) _kick = kicks[_shown];
  }

  void _onKicked() => setState(() {
    if (_kick == null) return;
    _kick = null;
    _shown++;
    _playNext();
    if (_kick == null) _isReplay = false;
  });

  void _say(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _choose(PenaltyTurn turn, PenaltyDirection direction) async {
    if (_isChoosing) return;
    final loc = AppLocalizations.of(context)!;
    setState(() => _isChoosing = true);
    try {
      final answer = await ref
          .read(penaltyRepositoryProvider)!
          .choose(widget.duelId, turn.turn, direction, hint: _hint);
      if (!mounted) return;
      switch (answer) {
        case PenaltyAccepted(:final duel):
          _take(duel);
        case PenaltyRefused():
          // It ended in some other way: that is what is shown then.
          await _load();
      }
    } catch (error) {
      debugPrint('A penalty was not sent: $error');
      if (mounted) _say(loc.unknown_error_try_again);
    }
    if (!mounted) return;
    setState(() => _isChoosing = false);
    _plan();
  }

  Future<void> _tell(PenaltyTurn turn, PenaltyDirection? direction) async {
    setState(() => _hint = direction);
    if (_duel?.mode != PenaltyMode.live || direction == null) return;
    try {
      await ref
          .read(penaltyRepositoryProvider)
          ?.hint(widget.duelId, turn.turn, direction);
    } catch (error) {
      // It goes with the shot too.
      debugPrint('A hint was not sent: $error');
    }
  }

  Future<void> _answer({required bool isAccepted}) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isBusy = true);
    PenaltyAnswer? answer;
    try {
      answer = await ref
          .read(penaltyRepositoryProvider)
          ?.answer(widget.duelId, isAccepted: isAccepted);
    } catch (error) {
      debugPrint('Answering a penalty duel failed: $error');
    }
    if (!mounted) return;
    setState(() => _isBusy = false);
    ref.invalidate(penaltyDuelsProvider);
    switch (answer) {
      case PenaltyAccepted() when !isAccepted:
        _leave();
      case PenaltyAccepted(:final duel):
        _take(duel);
        _plan();
      case PenaltyRefused() when !isAccepted:
        _leave();
      case PenaltyRefused():
        await _load();
      case null:
        _say(loc.unknown_error_try_again);
    }
  }

  void _leave() => context.canPop() ? context.pop() : context.go('/play');

  void _toOpponents() {
    final pages = GoRouter.of(
      context,
    ).routerDelegate.currentConfiguration.matches;
    // Usually it was opened from there.
    if (pages.length > 1 &&
        pages[pages.length - 2].matchedLocation == '/penalty') {
      context.pop();
    } else {
      context.pushReplacementNamed('penalty');
    }
  }

  void _toSend(FriendProfile friend) => context.pushReplacementNamed(
    'sendPenalty',
    pathParameters: {'friendId': friend.id},
  );

  Future<void> _playAgain(FriendProfile? opponent) async {
    setState(() => _isBusy = true);
    if (opponent != null) {
      var isHere = false;
      try {
        final opponents = await ref.read(penaltyOpponentsProvider.future);
        isHere = opponents.friends.any(
          (friend) => friend.profile.id == opponent.id && friend.isHere,
        );
      } catch (error) {
        debugPrint('Loading the opponents failed: $error');
      }
      if (!mounted) return;
      if (!isHere) return _toSend(opponent);
    }
    final duel = await startPenalty(context, ref, friend: opponent);
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (duel == null) return;
    context.pushReplacementNamed(
      'penaltyDuel',
      pathParameters: {'duelId': duel.id},
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    // Kept loaded, so that a rematch knows at once whether the friend is here.
    ref.listen(penaltyOpponentsProvider, (_, _) {});
    final duel = _duel;
    return ReadsEvents(
      isShown: (event) => event.penaltyId == widget.duelId,
      child: Scaffold(
        appBar: AppBar(title: Text(loc.penalty_title)),
        body: duel != null
            ? _body(loc, duel)
            : _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _hasError
            ? MessageView.error(
                text: loc.penalty_load_error,
                onRetry: () {
                  setState(() => _isLoading = true);
                  _load();
                },
              )
            : MessageView(
                text: loc.penalty_not_found,
                actionLabel: loc.penalty_other_opponent,
                onAction: _toOpponents,
              ),
      ),
    );
  }

  Widget _body(AppLocalizations loc, PenaltyDuel duel) {
    final me =
        ref.watch(profileProvider(null)).valueOrNull?.profile ??
        const FriendProfile(id: '', nickname: '');
    final opponent = duel.opponent;
    if (_kick != null) return _game(loc, duel, me);
    if (duel.status == PenaltyStatus.finished) {
      return PenaltyEnd(
        me: me,
        duel: duel,
        onReplay: () => setState(() {
          _isReplay = true;
          _shown = 0;
          _playNext();
        }),
        onAgain: _isBusy ? null : () => _playAgain(opponent),
        onOther: _toOpponents,
      );
    }
    if (opponent != null) {
      final name = opponent.nickname;
      final sendInstead = PenaltyNotice(
        me: me,
        opponent: opponent,
        title: duel.status == PenaltyStatus.declined
            ? loc.penalty_declined(name)
            : loc.penalty_no_answer(name),
        text: loc.penalty_send_instead,
        actions: [
          (label: loc.penalty_send_action, onTap: () => _toSend(opponent)),
          (label: loc.penalty_other_opponent, onTap: _toOpponents),
        ],
      );
      final isInvited = duel.status == PenaltyStatus.invited;
      if (!duel.isOpen) {
        if (duel.mode == PenaltyMode.live && duel.kicks.isNotEmpty) {
          return PenaltyNotice(
            me: me,
            opponent: opponent,
            title: loc.penalty_interrupted,
            text: loc.penalty_interrupted_text,
            actions: [
              (
                label: loc.penalty_rematch,
                onTap: _isBusy ? null : () => _playAgain(opponent),
              ),
              (label: loc.penalty_other_opponent, onTap: _toOpponents),
            ],
          );
        }
        return duel.isCreator
            ? sendInstead
            : MessageView(
                text: loc.penalty_not_found,
                actionLabel: loc.penalty_other_opponent,
                onAction: _toOpponents,
              );
      }
      if (duel.mode == PenaltyMode.sent && duel.isCreator) {
        final hours = ref
            .watch(appSettingsProvider)
            .valueOrNull?['penalty_answer_hours'];
        final isNew =
            DateTime.now().difference(duel.createdAt) <
            const Duration(minutes: 5);
        return PenaltyNotice(
          me: me,
          opponent: opponent,
          title: loc.penalty_sent_title,
          text: isNew && hours != null
              ? loc.penalty_sent_wait(name, hours)
              : loc.penalty_sent_open(name),
          actions: [
            (
              label: loc.penalty_meanwhile,
              onTap: _isBusy ? null : () => _playAgain(null),
            ),
            (label: loc.penalty_back, onTap: () => context.go('/play')),
          ],
        );
      }
      if (duel.mode == PenaltyMode.live && isInvited) {
        return PenaltyNotice(
          me: me,
          opponent: opponent,
          title: duel.isCreator
              ? loc.penalty_waiting_title
              : loc.penalty_invited(name),
          text: duel.isCreator
              ? loc.penalty_waiting_text(name)
              : loc.penalty_invited_live(name),
          isWaiting: duel.isCreator,
          actions: [
            if (!duel.isCreator)
              (
                label: loc.penalty_accept,
                onTap: _isBusy ? null : () => _answer(isAccepted: true),
              ),
            (
              label: duel.isCreator ? loc.penalty_cancel : loc.penalty_decline,
              onTap: _isBusy ? null : () => _answer(isAccepted: false),
            ),
          ],
        );
      }
    } else if (!duel.isOpen) {
      return MessageView(
        text: loc.penalty_not_found,
        actionLabel: loc.penalty_other_opponent,
        onAction: _toOpponents,
      );
    }
    return _game(loc, duel, me);
  }

  Widget _game(AppLocalizations loc, PenaltyDuel duel, FriendProfile me) {
    final kick = _kick;
    final turn = duel.current;
    final isMine = kick?.isMine ?? turn?.isMine ?? true;
    final isSent = turn?.myChoice != null || _isChoosing;
    final turnEnd = _turnEnd;
    final number = kick?.turn ?? turn?.turn ?? 1;
    final canChoose = kick == null && turn != null && !isSent;
    return ListView(
      children: [
        PenaltyBoard(
          me: me,
          duel: duel,
          kicks: duel.kicks.sublist(0, _shown),
          isMyTurn: isMine,
        ),
        if (duel.mode == PenaltyMode.live && !_isReplay)
          PenaltyTimer(
            key: ValueKey(_timedTurn),
            end: canChoose ? turnEnd : null,
          ),
        PenaltyScene(
          me: me,
          opponent: duel.opponent,
          isMine: isMine,
          kick: kick,
          onKicked: _onKicked,
          role: loc.penaltyRole(duel, number, isMine: isMine),
          talk: kick != null || turn == null
              ? null
              : loc.penaltyTalk(duel, turn, isSent: isSent),
          onChosen: canChoose ? (direction) => _choose(turn, direction) : null,
        ),
        PenaltyPanel(
          duel: duel,
          turn: turn,
          isMine: isMine,
          hint: _hint,
          onHint: canChoose && duel.mode != PenaltyMode.sent
              ? (direction) => _tell(turn, direction)
              : null,
          onSkip: _isReplay
              ? () => setState(() {
                  _isReplay = false;
                  _kick = null;
                  _shown = duel.kicks.length;
                })
              : null,
          onDecline:
              duel.mode == PenaltyMode.sent &&
                  duel.status == PenaltyStatus.invited &&
                  !isSent
              ? () => _answer(isAccepted: false)
              : null,
        ),
      ],
    );
  }
}
