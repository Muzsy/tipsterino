import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';

import '../../domain/more_less_game.dart';
import '../more_less_labels.dart';
import 'more_less_scene.dart';

/// Below the piles: the question with its two answers, then what the others said.
class MoreLessPanel extends StatelessWidget {
  const MoreLessPanel({
    super.key,
    required this.game,
    required this.turn,
    required this.question,
    required this.isCaptain,
    required this.isGrown,
    required this.isAnswered,
    required this.onChosen,
    required this.onCaptain,
    this.isWide = false,
  });

  final MoreLessGame game;
  final int turn;
  final MoreLessQuestion question;

  /// Whether the armband is on.
  final bool isCaptain;

  /// Whether the second pile is whole.
  final bool isGrown;

  /// Whether nothing can be said any more.
  final bool isAnswered;
  final ValueChanged<MoreLessChoice> onChosen;
  final ValueChanged<bool> onCaptain;

  /// Beside the piles and not below them.
  final bool isWide;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    // The page does not jump between a question and its answer.
    constraints: BoxConstraints(minHeight: isWide ? 0 : 252),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: isGrown
          ? _result(context)
          : isAnswered
          ? _waiting(context)
          : _question(context),
    ),
  );

  Widget _question(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final style = AppSkin.of(context).style;
    final textTheme = Theme.of(context).textTheme;
    final round = question.round;
    final buttons = [
      for (final choice in MoreLessChoice.values)
        _Answer(
          choice: choice,
          colors: choice == MoreLessChoice.more
              ? style.moreScene
              : style.lessScene,
          onTap: () => onChosen(choice),
        ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            loc.moreLessQuestion(game, question),
            textAlign: TextAlign.center,
            style: textTheme.titleLarge,
          ),
        ),
        Text(
          loc.more_less_only_league(round.league),
          textAlign: TextAlign.center,
          style: textTheme.bodySmall,
        ),
        if (isWide)
          ...buttons
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [for (final button in buttons) Expanded(child: button)],
            ),
          ),
        // Nothing doubles in extra time.
        if (turn <= MoreLessGame.turns)
          _Captain(
            isOn: isCaptain,
            onChanged: game.isCaptainUsed(turn) ? null : onCaptain,
          ),
        if (isWide)
          Text(
            loc.more_less_keys,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall,
          ),
      ],
    );
  }

  Widget _waiting(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isWaiting = game.isLive && game.answerOf(game.me.seat, turn) == null;
    return Center(
      heightFactor: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Text(
          isWaiting ? loc.more_less_wait_others : loc.more_less_reveal,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
    );
  }

  Widget _result(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    final others = game.others;
    final speaker = others
        .where((other) => game.answerOf(other.seat, turn)?.isRight ?? false)
        .followedBy(others)
        .firstOrNull;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        const SizedBox(height: 6),
        Semantics(
          liveRegion: true,
          child: Text(
            loc.moreLessValues(question) ?? '',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge,
          ),
        ),
        if (speaker != null)
          PopIn(
            child: Row(
              spacing: 10,
              children: [
                PenaltyFace(profile: speaker.profile, size: 48),
                Expanded(
                  child: Card(
                    margin: EdgeInsets.zero,
                    color: skin.palette.raised,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Text(loc.moreLessOthers(game, turn)),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer({
    required this.choice,
    required this.colors,
    required this.onTap,
  });

  final MoreLessChoice choice;
  final SceneColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 64),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        backgroundColor: colors.ground,
        foregroundColor: colors.text,
        side: skin.look == AppLook.calm
            ? BorderSide(color: skin.palette.line)
            : null,
      ),
      onPressed: onTap,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            SizedBox.square(
              dimension: 26,
              child: ChoiceArrow(choice, color: colors.text),
            ),
            Text(
              choice == MoreLessChoice.more
                  ? loc.more_less_more
                  : loc.more_less_less,
              style: TextStyle(fontSize: 21 * skin.style.displayScale),
            ),
          ],
        ),
      ),
    );
  }
}

class _Captain extends StatelessWidget {
  const _Captain({required this.isOn, required this.onChanged});

  final bool isOn;

  /// Null when it was used in this half.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final onChanged = this.onChanged;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: isOn ? skin.palette.tint : null,
      child: CheckboxListTile(
        value: isOn,
        onChanged: onChanged == null ? null : (value) => onChanged(value!),
        secondary: Opacity(
          opacity: onChanged == null ? 0.5 : 1,
          child: SvgPicture.asset(
            skin.look.moreLessAsset('band.svg'),
            width: 48,
            excludeFromSemantics: true,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        title: Text(
          loc.more_less_captain,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        subtitle: Text(
          onChanged == null
              ? loc.more_less_captain_used
              : loc.more_less_captain_hint,
        ),
      ),
    );
  }
}
