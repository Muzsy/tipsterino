import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/reads_events.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_figure.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_layout.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_notice.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_notice.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_panel.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/card_battle.dart';
import '../card_battle_labels.dart';
import '../start_card_battle.dart';
import '../state/card_battle_providers.dart';
import '../widgets/card_battle_board.dart';
import '../widgets/card_battle_end.dart';
import '../widgets/card_battle_panel.dart';
import '../widgets/card_battle_scene.dart';

/// A game from the invitation to its result. The server deals the cards and counts the
/// rounds; the screen shows each round before it goes on.
class CardBattleGameScreen extends ConsumerStatefulWidget {
  const CardBattleGameScreen({super.key, required this.battleId});

  final String battleId;

  @override
  ConsumerState<CardBattleGameScreen> createState() =>
      _CardBattleGameScreenState();
}

class _CardBattleGameScreenState extends ConsumerState<CardBattleGameScreen> {
  static const _dealTime = Duration(milliseconds: 2900);

  CardBattle? _battle;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isAsking = false;
  bool _isBusy = false;
  Timer? _next;

  /// Shows the cards, or takes the round further.
  Timer? _show;

  /// Lays the chosen card when the time is up.
  Timer? _lastMoment;

  /// The rounds whose end was seen.
  int _shown = 0;
  bool _isDeal = false;
  CardStage _stage = CardStage.open;

  /// What the user holds over the table, and with what topic it was sent.
  int? _chosen;
  bool _isSending = false;
  CardTopic? _sentTopic;

  /// When the time of the step is up, and after how many cards that step is.
  DateTime? _turnEnd;
  int? _timedStep;

  /// Whether the user has not heard of the result yet.
  late final bool _isNews;

  @override
  void initState() {
    super.initState();
    _isNews = ref.read(newsProvider).cardBattleIds.contains(widget.battleId);
    _load();
  }

  @override
  void dispose() {
    _next?.cancel();
    _show?.cancel();
    _lastMoment?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    _next?.cancel();
    if (_isAsking) return;
    _isAsking = true;
    try {
      final battle = await ref
          .read(cardBattleRepositoryProvider)
          ?.fetch(widget.battleId);
      if (!mounted) return;
      _hasError = false;
      _isLoading = false;
      if (battle != null) {
        _take(battle);
      } else {
        // Called off or deleted.
        setState(() => _battle = null);
      }
    } catch (error) {
      debugPrint('Loading a card battle failed: $error');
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

  /// What the other one does is asked for again and again.
  void _plan() {
    _next?.cancel();
    final battle = _battle;
    if (!mounted || battle == null || battle.isMachine || !battle.isOpen) {
      return;
    }
    if (battle.status == CardBattleStatus.invited || battle.isLive) {
      _next = Timer(const Duration(seconds: 1), _load);
    } else if (!(battle.turn?.isMine ?? false)) {
      // They may be here too, and then it goes on at once.
      _next = Timer(const Duration(seconds: 5), _load);
    }
  }

  void _take(CardBattle battle) {
    final old = _battle;
    // An answer that was overtaken by a later one.
    if (old != null &&
        (battle.steps < old.steps || !old.isOpen && battle.isOpen)) {
      return;
    }
    if (old != null &&
        (old.status != battle.status || old.steps != battle.steps)) {
      ref.invalidate(cardBattlesProvider);
    }
    setState(() {
      _battle = battle;
      if (old == null) _shown = _seenRounds(battle);
      final isBeginning =
          battle.status == CardBattleStatus.playing &&
          battle.cards.isNotEmpty &&
          battle.cards.every((card) => card.round == null);
      if (isBeginning &&
          (old == null || old.cards.isEmpty || !_isPlaying(old))) {
        _isDeal = true;
        _show?.cancel();
        _show = Timer(_dealTime, () {
          setState(() => _isDeal = false);
          _advance();
        });
      }
      final turn = battle.turn;
      final left = turn?.timeLeft;
      if (turn == null || !turn.isMine || left == null) {
        _timedStep = null;
        _turnEnd = null;
        _lastMoment?.cancel();
      } else if (_timedStep != battle.steps) {
        _timedStep = battle.steps;
        _turnEnd = DateTime.now().add(left);
        _lastMoment?.cancel();
        _lastMoment = Timer(
          left - const Duration(milliseconds: 400),
          _layInLastMoment,
        );
      }
    });
    _advance();
  }

  static bool _isPlaying(CardBattle battle) =>
      battle.status == CardBattleStatus.playing;

  /// Only what the other one has done since the last step of the user is shown again.
  int _seenRounds(CardBattle battle) {
    final over = battle.roundsOver;
    if (battle.isMachine ||
        battle.isLive ||
        battle.isTimedOut ||
        !battle.isOpen && !_isNews) {
      return over;
    }
    final last = battle.rounds
        .where((round) => round.isOver && round.number < CardBattle.lastRound)
        .lastOrNull;
    return last != null && last.isMine ? last.number - 1 : over;
  }

  /// Turns the cards of the next round, if both are there.
  void _advance() {
    final battle = _battle;
    if (!mounted ||
        battle == null ||
        _isDeal ||
        _stage != CardStage.open ||
        battle.roundsOver <= _shown) {
      return;
    }
    final isLast = _shown + 1 == CardBattle.lastRound;
    final hadCard = battle.round(_shown + 1)?.isMine == false;
    setState(() => _stage = CardStage.laid);
    _show?.cancel();
    _show = Timer(
      Duration(
        milliseconds: isLast
            ? 2300
            : hadCard
            ? 500
            : 900,
      ),
      () {
        setState(() => _stage = CardStage.up);
        _show = Timer(const Duration(milliseconds: 1000), () {
          setState(() => _stage = CardStage.result);
          _show = Timer(const Duration(milliseconds: 3000), () {
            setState(() {
              _shown++;
              _stage = CardStage.open;
              _chosen = null;
              _sentTopic = null;
            });
            _advance();
          });
        });
      },
    );
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  /// Whether the user can lay a card now.
  bool get _canLay {
    final battle = _battle;
    return battle != null &&
        !_isDeal &&
        !_isSending &&
        _stage == CardStage.open &&
        battle.roundsOver == _shown &&
        (battle.turn?.isMine ?? false);
  }

  void _layInLastMoment() {
    final battle = _battle;
    if (battle == null || !_canLay || _chosen == null) return;
    final topics = CardTopic.values
        .where((topic) => !battle.isUsed(topic))
        .toList();
    _lay(
      battle.round(_shown + 1) != null
          ? null
          : topics[Random().nextInt(topics.length)],
    );
  }

  Future<void> _lay(CardTopic? topic) async {
    final number = _chosen;
    if (!_canLay || number == null) return;
    final loc = AppLocalizations.of(context)!;
    setState(() {
      _isSending = true;
      _sentTopic = topic;
    });
    try {
      final reply = await ref
          .read(cardBattleRepositoryProvider)!
          .play(widget.battleId, _shown + 1, number, topic);
      if (!mounted) return;
      _isSending = false;
      if (reply case CardBattleAccepted(:final battle?)) {
        _take(battle);
      } else {
        // It ended in some other way: that is what is shown then.
        await _load();
      }
    } catch (error) {
      debugPrint('A card was not sent: $error');
      if (!mounted) return;
      _isSending = false;
      _say(loc.unknown_error_try_again);
    }
    if (!mounted) return;
    setState(() {
      // The time may have laid another one.
      final laid = _battle?.cardOf(_shown + 1);
      if (laid != null) {
        _chosen = laid.number;
      } else {
        _sentTopic = null;
      }
    });
    _plan();
  }

  Future<void> _answer({required bool isAccepted}) async {
    final loc = AppLocalizations.of(context)!;
    final isCreator = _battle?.isCreator ?? false;
    setState(() => _isBusy = true);
    CardBattleReply? reply;
    try {
      reply = await ref
          .read(cardBattleRepositoryProvider)
          ?.answer(widget.battleId, isAccepted: isAccepted);
    } catch (error) {
      debugPrint('Answering an invitation failed: $error');
    }
    if (!mounted) return;
    setState(() => _isBusy = false);
    ref.invalidate(cardBattlesProvider);
    if (reply == null) return _say(loc.unknown_error_try_again);
    if (!isAccepted) return isCreator ? _toOptions() : _leave();
    if (reply case CardBattleAccepted(:final battle?)) {
      _take(battle);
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
        pages[pages.length - 2].matchedLocation == '/card-battle') {
      context.pop();
    } else {
      context.pushReplacementNamed('cardBattle');
    }
  }

  Future<void> _start({FriendProfile? friend, String? rematchOf}) async {
    setState(() => _isBusy = true);
    final battle = await startCardBattle(
      context,
      ref,
      friend: friend,
      rematchOf: rematchOf,
    );
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (battle == null) return;
    context.pushReplacementNamed(
      'cardBattleGame',
      pathParameters: {'battleId': battle.id},
    );
  }

  bool get _isOnTable {
    final battle = _battle;
    if (battle == null || battle.cards.isEmpty) return false;
    return battle.status == CardBattleStatus.playing ||
        battle.status == CardBattleStatus.finished &&
            _shown < battle.roundsOver;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final battle = _battle;
    return ReadsEvents(
      isShown: (event) => event.cardBattleId == widget.battleId,
      child: Scaffold(
        appBar: AppBar(
          // Some looks have wide letters.
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(loc.card_battle_title),
          ),
          actions: [
            if (_isOnTable)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(child: Text(loc.card_battle_round(_shown + 1))),
              ),
          ],
        ),
        body: battle != null
            ? _body(loc, battle)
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

  Widget _body(AppLocalizations loc, CardBattle battle) {
    final me =
        ref.watch(profileProvider(null)).valueOrNull?.profile ??
        const FriendProfile(id: '', nickname: '');
    if (_isOnTable) return _table(loc, battle, me);
    final name = loc.cardOpponent(battle);
    final figures = PenaltyFigures(
      colors: AppSkin.of(context).style.moreScene,
      left: MoreLessFigure(profile: me),
      right: MoreLessFigure(profile: battle.opponent),
    );
    if (battle.status == CardBattleStatus.finished) {
      return CardBattleEnd(
        me: me,
        battle: battle,
        onAgain: _isBusy
            ? null
            : () => _start(friend: battle.opponent, rematchOf: battle.id),
        onOther: _toOptions,
      );
    }
    if (battle.isInvitation) {
      final hours =
          ref.watch(
            appSettingsProvider.select(
              (settings) => settings.valueOrNull?['card_battle_answer_hours'],
            ),
          ) ??
          24;
      return MoreLessNotice(
        top: figures,
        title: loc.card_battle_invited(name),
        text: battle.status == CardBattleStatus.invited
            ? loc.card_battle_invited_live(name)
            : loc.card_battle_invited_text(hours),
        details: [
          Text(
            loc.cardLeague(battle),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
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
    }
    if (battle.status == CardBattleStatus.invited) {
      return MoreLessNotice(
        top: figures,
        title: loc.card_battle_waiting_title,
        text: loc.card_battle_waiting_text(name),
        isWaiting: true,
        actions: [
          (
            label: loc.card_battle_begin,
            onTap: _isBusy ? null : () => _answer(isAccepted: true),
          ),
          (
            label: loc.more_less_cancel,
            onTap: _isBusy ? null : () => _answer(isAccepted: false),
          ),
        ],
      );
    }
    return MoreLessNotice(
      top: figures,
      title: loc.card_battle_over,
      text: loc.card_battle_over_text,
      actions: [
        (label: loc.more_less_other_opponent, onTap: _toOptions),
        (label: loc.more_less_back, onTap: () => context.go('/play')),
      ],
    );
  }

  Widget _table(AppLocalizations loc, CardBattle battle, FriendProfile me) {
    final number = _shown + 1;
    final open = _isDeal ? null : battle.round(number);
    final isShowing = _stage != CardStage.open;
    final isMyTurn = battle.turn?.isMine ?? false;
    final name = loc.cardOpponent(battle);
    // The last card is not on the table before its round.
    final laid = open == null ? null : battle.cardOf(number);
    final mine =
        laid ??
        battle.cards.where((card) => card.number == _chosen).firstOrNull;
    final topic = _isDeal ? battle.finalTopic : open?.topic ?? _sentTopic;
    final isLaid = laid != null || _isSending;
    final result = _stage == CardStage.result ? open : null;
    // Somebody who is not here has a day.
    final isLeft =
        !_isDeal &&
        !isShowing &&
        !_isSending &&
        !battle.isMachine &&
        !battle.isLive &&
        !isMyTurn;
    final scene = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (battle.isLive)
          PenaltyTimer(
            key: ValueKey(_timedStep),
            end: _canLay ? _turnEnd : null,
            full: CardBattle.turnTime,
          ),
        Flexible(
          child: CardBattleScene(
            // The cards of the next round are other cards.
            key: ValueKey(number),
            me: me,
            opponent: battle.opponent,
            isPrevious: battle.isPrevious,
            stage: _stage,
            topic: topic,
            sign: topic != null
                ? loc.cardTopic(topic, battle)
                : isMyTurn
                ? loc.card_battle_you_next
                : loc.card_battle_they_next(name),
            value: open?.value ?? battle.turn?.value ?? 1,
            hasToken: !_isDeal,
            myCard: mine,
            otherCard: open?.otherCard,
            hasOtherCard: isShowing || open != null && !open.isMine,
            isMyTurn: isMyTurn && !_isDeal && !_isSending,
            winner: _stage == CardStage.result ? open?.winner : null,
            verdict: open == null ? null : loc.cardVerdict(battle, open),
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;
        final isLow = !isWide && constraints.maxHeight < 700;
        final board = CardBattleBoard(
          me: me,
          battle: battle,
          isLow: isLow,
          shown: _stage == CardStage.result ? number : _shown,
        );
        final panel = isLeft
            ? _left(loc, battle, name)
            : CardBattlePanel(
                battle: battle,
                round: number,
                hand: [
                  for (final card in battle.cards)
                    if (card.round == null || card.round! > _shown) card,
                ],
                chosen: mine,
                onChosen: (card) {
                  if (!_canLay) return;
                  setState(() => _chosen = card.number);
                  if (open != null) _lay(null);
                },
                onLaid: _lay,
                isDeal: _isDeal,
                result: result,
                message: isShowing
                    ? number == CardBattle.lastRound
                          ? loc.card_battle_one_left
                          : loc.card_battle_reveal
                    : isLaid
                    ? open != null && !open.isMine
                          ? loc.card_battle_reveal
                          : battle.isMachine
                          ? loc.card_battle_their_card_machine
                          : loc.card_battle_their_card(name)
                    : null,
                isLow: isLow,
                pictureHeight: isWide
                    ? 56
                    : ((constraints.maxHeight - (isLow ? 474 : 590)) / 2).clamp(
                        24,
                        60,
                      ),
              );
        if (isWide) {
          return ListView(
            children: [
              board,
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Row(
                    children: [
                      Expanded(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: max(270, constraints.maxHeight - 84),
                          ),
                          child: scene,
                        ),
                      ),
                      SizedBox(width: 380, child: panel),
                    ],
                  ),
                ),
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
                  // The numbers are in the hand too.
                  minScene: 125,
                  height:
                      sliver.viewportMainAxisExtent -
                      sliver.precedingScrollExtent,
                  scene: scene,
                  panel: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: CardBattleScene.maxWidth,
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
    );
  }

  /// The other one comes later.
  Widget _left(AppLocalizations loc, CardBattle battle, String name) {
    final textTheme = Theme.of(context).textTheme;
    final hours =
        (battle.expiresAt?.difference(DateTime.now()).inHours ?? -1) + 1;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              loc.card_battle_sent_title(name),
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
          ),
          Text(
            hours < 1
                ? loc.card_battle_sent_soon
                : loc.card_battle_sent_text(loc.card_battle_sent_hours(hours)),
            textAlign: TextAlign.center,
          ),
          FilledButton(
            onPressed: _isBusy ? null : _start,
            child: Text(loc.more_less_meanwhile),
          ),
          OutlinedButton(
            onPressed: () => context.go('/play'),
            child: Text(loc.more_less_back),
          ),
        ],
      ),
    );
  }
}
