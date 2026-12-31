import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';

import '../../domain/card_battle.dart';
import '../card_battle_labels.dart';
import 'club_card_view.dart';
import 'topic_icon.dart';

/// Below the table, or beside it: the cards in the hand and what to do with them.
class CardBattlePanel extends StatelessWidget {
  const CardBattlePanel({
    super.key,
    required this.battle,
    required this.round,
    required this.hand,
    required this.chosen,
    required this.onChosen,
    required this.onLaid,
    this.isDeal = false,
    this.result,
    this.message,
    this.isLow = false,
    this.pictureHeight = 52,
  });

  final CardBattle battle;

  /// The round on the table.
  final int round;

  /// What is still in the hand; [chosen] too, until it is laid.
  final List<ClubCard> hand;
  final ClubCard? chosen;

  /// Lays it at once when it is the answer to a topic.
  final ValueChanged<ClubCard> onChosen;

  /// Lays the chosen card with the topic that the user says.
  final ValueChanged<CardTopic> onLaid;

  /// Before the first round.
  final bool isDeal;

  /// The round that has just ended.
  final CardRound? result;

  /// In the place of the cards.
  final String? message;

  /// On a low screen, such as a phone with the bars of the browser.
  final bool isLow;

  /// The place of the crest on a card, when the hand has two rows.
  final double pictureHeight;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final result = this.result;
    final message = this.message;
    final isShown = result == null && message == null;
    return Padding(
      padding: isLow
          ? const EdgeInsets.fromLTRB(14, 8, 14, 8)
          : const EdgeInsets.fromLTRB(14, 12, 14, 16),
      child: Stack(
        fit: StackFit.passthrough,
        alignment: Alignment.center,
        children: [
          // Keeps its place: the page does not jump between a step and its result.
          Visibility(
            visible: isShown,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            child: isDeal ? _deal(context, loc) : _step(context, loc),
          ),
          if (result != null)
            Positioned.fill(child: _result(context, loc, result))
          else if (message != null)
            Positioned.fill(child: _message(context, loc, message)),
        ],
      ),
    );
  }

  Widget _column(List<Widget> children) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: isLow ? 6 : 10,
    children: children,
  );

  Widget _title(BuildContext context, String title, String? text) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [
        Semantics(
          liveRegion: true,
          child: isLow
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    style: textTheme.titleLarge?.apply(fontSizeFactor: 0.85),
                  ),
                )
              : Text(
                  title,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge,
                ),
        ),
        // On a low screen the table and the button tell the same.
        if (text != null && !isLow)
          Text(text, textAlign: TextAlign.center, style: textTheme.bodyMedium),
      ],
    );
  }

  Widget _hand({CardTopic? topic, bool canChoose = false}) => _Hand(
    isLow: isLow,
    children: [
      for (final (index, card) in hand.indexed)
        PopIn(
          key: ValueKey(card.number),
          delay: Duration(milliseconds: isDeal ? 110 * index : 0),
          from: const Offset(0, -2),
          child: HandCard(
            card: card,
            isPrevious: battle.isPrevious,
            topic: topic,
            isChosen: card.number == chosen?.number,
            pictureHeight: hand.length > 3
                ? pictureHeight
                : (pictureHeight * 1.5).clamp(0, 60),
            onTap: canChoose ? () => onChosen(card) : null,
          ),
        ),
    ],
  );

  Widget _deal(BuildContext context, AppLocalizations loc) => _column([
    _title(
      context,
      loc.card_battle_deal_title(
        loc.cardTopic(battle.finalTopic, battle).toLowerCase(),
      ),
      loc.card_battle_deal_text,
    ),
    _hand(),
    _league(context, loc),
  ]);

  Widget _league(BuildContext context, AppLocalizations loc) => Text(
    loc.cardLeague(battle),
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodySmall,
  );

  Widget _step(BuildContext context, AppLocalizations loc) {
    final open = battle.round(round);
    final isMine = battle.turn?.isMine ?? false;
    final chosen = this.chosen;
    final Widget title;
    final Widget action;
    var topic = open?.topic;
    if (open == null && isMine) {
      title = _title(
        context,
        isLow && chosen == null
            ? loc.card_battle_pick_card
            : loc.card_battle_your_call,
        chosen == null ? loc.card_battle_pick_card : loc.cardWhatFor(chosen),
      );
      action = _Topics(
        battle: battle,
        card: chosen,
        isLow: isLow,
        onChosen: onLaid,
      );
    } else if (open == null) {
      title = _title(
        context,
        loc.card_battle_their_call(_name(loc, isFirst: true)),
        loc.card_battle_their_call_text,
      );
      action = FilledButton(
        style: FilledButton.styleFrom(minimumSize: Size(0, isLow ? 50 : 60)),
        onPressed: null,
        child: Text(loc.card_battle_wait, textAlign: TextAlign.center),
      );
    } else {
      topic = open.topic;
      title = _title(
        context,
        loc.cardRule(open.topic, battle),
        battle.isMachine
            ? loc.card_battle_has_laid_machine
            : loc.card_battle_has_laid(_name(loc, isFirst: true)),
      );
      // As tall as the buttons of the other steps.
      action = SizedBox(
        height: isLow ? 50 : 60,
        child: Center(
          child: Text(
            loc.card_battle_pick_card,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      );
    }
    return _column([
      title,
      _hand(topic: topic, canChoose: isMine),
      action,
      if (round < CardBattle.lastRound)
        Text.rich(
          TextSpan(
            text: '${loc.card_battle_last_topic} ',
            children: [
              TextSpan(
                text: loc.cardTopic(battle.finalTopic, battle),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
    ]);
  }

  String _name(AppLocalizations loc, {required bool isFirst}) =>
      battle.isMachine ? loc.penalty_machine : loc.cardOpponent(battle);

  Widget _message(BuildContext context, AppLocalizations loc, String message) {
    final open = battle.round(round);
    return Center(
      child: _title(
        context,
        message,
        round == CardBattle.lastRound && open != null
            ? loc.cardRule(open.topic, battle)
            : null,
      ),
    );
  }

  Widget _result(
    BuildContext context,
    AppLocalizations loc,
    CardRound round,
  ) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            loc.cardOutcome(battle, round),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        // Only the machine has something to say; the words of a friend are not ours.
        if (battle.isMachine)
          PopIn(
            child: Row(
              spacing: 10,
              children: [
                const PenaltyFace(profile: null, size: 48),
                Expanded(
                  child: Card(
                    margin: EdgeInsets.zero,
                    color: AppSkin.of(context).palette.raised,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Text(loc.cardRobotLine(round)),
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          _league(context, loc),
      ],
    ),
  );
}

/// Three cards in a row, four in two rows of two.
class _Hand extends StatelessWidget {
  const _Hand({required this.isLow, required this.children});

  final bool isLow;

  final List<Widget> children;

  static const _gap = 7.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = children.length == 4 ? 2 : 3;
      // A few cards are not larger than many.
      final width = ((constraints.maxWidth - 2 * _gap) / 3).clamp(0.0, 150.0);
      final wide = columns == 2
          ? ((constraints.maxWidth - 40 - _gap) / 2).clamp(0.0, 150.0)
          : width;
      return Center(
        heightFactor: 1,
        child: SizedBox(
          width: columns * wide + (columns - 1) * _gap + 0.01,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: _gap,
            runSpacing: isLow ? 7 : 9,
            children: [
              for (final child in children)
                SizedBox(key: child.key, width: wide, child: child),
            ],
          ),
        ),
      );
    },
  );
}

/// The three topics with the numbers of the chosen card.
class _Topics extends StatelessWidget {
  const _Topics({
    required this.battle,
    required this.card,
    required this.isLow,
    required this.onChosen,
  });

  final CardBattle battle;

  /// Null before a card is chosen.
  final ClubCard? card;
  final bool isLow;
  final ValueChanged<CardTopic> onChosen;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final AppSkin(:style, :palette) = AppSkin.of(context);
    final card = this.card;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          for (final topic in CardTopic.values)
            if ((battle.isUsed(topic), card == null) case (
              final isUsed,
              final isEmpty,
            ))
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: Size(0, isLow ? 50 : 60),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                  ),
                  onPressed: isUsed || isEmpty ? null : () => onChosen(topic),
                  child: Builder(
                    builder: (context) => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 5,
                            children: [
                              TopicIcon(
                                topic,
                                size: 16,
                                color:
                                    DefaultTextStyle.of(context).style.color ??
                                    palette.muted,
                              ),
                              Text(
                                loc.cardTopic(topic, battle),
                                style: const TextStyle(fontSize: 14.5),
                              ),
                            ],
                          ),
                          Text(
                            isUsed
                                ? loc.card_battle_used
                                : card == null
                                ? '–'
                                : loc.cardValue(card, topic),
                            style: TextStyle(
                              fontSize: (isUsed ? 15 : 21) * style.displayScale,
                              height: 1.05,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
