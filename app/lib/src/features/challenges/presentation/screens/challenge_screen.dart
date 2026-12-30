import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/reads_events.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/features/hats/hats.dart';
import 'package:tipsterino/src/features/match_questions/presentation/widgets/match_questions_section.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_frame.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/scoreboard.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/ringed_avatar.dart';
import 'package:tipsterino/src/shared/widgets/player_name.dart';

import '../../domain/challenge.dart';
import '../challenge_labels.dart';
import '../state/challenges_providers.dart';
import '../widgets/challenge_actions.dart';
import '../widgets/challenge_rules.dart';
import '../widgets/challenge_tip_row.dart';

/// One challenge: answering it, changing the tips, then following the result.
class ChallengeScreen extends ConsumerStatefulWidget {
  const ChallengeScreen({super.key, required this.challengeId});

  final String challengeId;

  @override
  ConsumerState<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends ConsumerState<ChallengeScreen> {
  /// Tips that are not sent yet.
  final ChallengeTips _changes = {};
  bool _isSending = false;

  /// Sends something and shows what came of it.
  Future<void> _run(
    Future<String?> Function(AppLocalizations loc) action,
  ) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isSending = true);
    String? message;
    try {
      message = await action(loc);
    } catch (error) {
      debugPrint('Answering the challenge failed: $error');
      message = loc.challenges_error_generic;
    }
    if (!mounted) return;
    ref
      ..invalidate(challengeProvider(widget.challengeId))
      ..invalidate(challengesProvider);
    setState(() => _isSending = false);
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit(ChallengeTips tips) => _run((loc) async {
    final answer = await ref
        .read(challengesRepositoryProvider)!
        .submitTips(widget.challengeId, tips);
    switch (answer) {
      case ChallengeSaved():
        _changes.clear();
        return loc.challenges_saved;
      case final ChallengeRefused refusal:
        return loc.challengeRefusal(refusal);
    }
  });

  Future<void> _decline(Challenge challenge) async {
    final loc = AppLocalizations.of(context)!;
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(
          loc.challenges_decline_question(challenge.opponent.nickname),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(loc.challenges_decline),
          ),
        ],
      ),
    );
    if (isSure != true || !mounted) return;
    await _run((loc) async {
      final isDeclined = await ref
          .read(challengesRepositoryProvider)!
          .decline(widget.challengeId);
      return isDeclined ? null : loc.challenges_error_over;
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(challengeProvider(widget.challengeId));
    final challenge = state.valueOrNull;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();

    return ReadsEvents(
      isShown: (event) => event.challengeId == widget.challengeId,
      child: Scaffold(
        appBar: AppBar(title: Text(loc.challenges_one)),
        bottomNavigationBar: challenge != null && challenge.canTipAt(now)
            ? _actions(loc, challenge, now)
            : null,
        body: challenge != null
            ? RefreshIndicator(
                onRefresh: () async {
                  try {
                    ref.invalidate(challengeProvider(widget.challengeId));
                    await ref.read(
                      challengeProvider(widget.challengeId).future,
                    );
                  } catch (_) {
                    // The last known state stays on screen.
                  }
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    _Header(challenge: challenge, now: now),
                    if (challenge.status == ChallengeStatus.finished)
                      _RematchButton(challenge.opponent.id),
                    if (challenge.style case final style?
                        when challenge.status == ChallengeStatus.finished)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: ChallengeEmoji(
                          challengeId: challenge.id,
                          style: style,
                          opponentName: challenge.opponent.nickname,
                          onSent: () => ref.invalidate(
                            challengeProvider(widget.challengeId),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    for (final match in challenge.matches)
                      _match(loc, challenge, match, now),
                    MatchQuestionsSection(
                      questions: challenge.questions,
                      matches: challenge.matches,
                      now: now,
                      isOpen: challenge.canTipAt(now),
                      onAnswered: () =>
                          ref.invalidate(challengeProvider(widget.challengeId)),
                      opponentName: challenge.opponent.nickname,
                    ),
                    const ChallengeRules(),
                  ],
                ),
              )
            : state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : state.hasError
            ? MessageView.error(
                text: loc.challenges_load_error,
                onRetry: () =>
                    ref.invalidate(challengeProvider(widget.challengeId)),
              )
            : MessageView(text: loc.challenges_not_found),
      ),
    );
  }

  Widget _actions(AppLocalizations loc, Challenge challenge, DateTime now) {
    final tips = {
      for (final match in challenge.matches)
        match.fixtureId: ?_changes[match.fixtureId] ?? match.myOutcome,
    };
    final isComplete = tips.length == challenge.matches.length;
    final needsAnswer = challenge.needsAnswerAt(now);
    final canSend = !_isSending && isComplete;
    return ChallengeActions(
      text: needsAnswer && !isComplete
          ? loc.challenges_accept_hint
          : loc.challenges_deadline(loc.dateTime(challenge.closesAt)),
      label: needsAnswer ? loc.challenges_accept : loc.challenges_save,
      onPressed: canSend && (needsAnswer || _changes.isNotEmpty)
          ? () => _submit(tips)
          : null,
      secondaryLabel: needsAnswer ? loc.challenges_decline : null,
      onSecondary: _isSending ? null : () => _decline(challenge),
    );
  }

  Widget _match(
    AppLocalizations loc,
    Challenge challenge,
    ChallengeMatch match,
    DateTime now,
  ) {
    final ChallengeMatch(:homeGoals, :awayGoals) = match;
    return MatchFrame(
      linkedFixtureId: match.fixtureId,
      helpedFixtureId: challenge.canTipAt(now) ? match.fixtureId : null,
      key: ValueKey(match.fixtureId),
      caption: match.leagueName,
      status: match.isVoid ? loc.tip_status_void : null,
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      center: homeGoals == null || awayGoals == null
          ? loc.time(match.kickoffAt)
          : '$homeGoals–$awayGoals',
      centerNote: loc.day(match.kickoffAt.toLocal()),
      child: challenge.canTipAt(now)
          ? OutcomeButtons(
              odds: (outcome) => match.odds[outcome]!,
              selected: _changes[match.fixtureId] ?? match.myOutcome,
              onSelected: _isSending
                  ? null
                  : (outcome) => setState(() {
                      if (outcome == match.myOutcome) {
                        _changes.remove(match.fixtureId);
                      } else {
                        _changes[match.fixtureId] = outcome;
                      }
                    }),
            )
          : Column(
              children: [
                ChallengeTipRow(
                  name: loc.challenges_you,
                  match: match,
                  outcome: match.myOutcome,
                  missingText: loc.challenges_no_tip,
                ),
                if (challenge.status == ChallengeStatus.accepted ||
                    challenge.status == ChallengeStatus.finished)
                  ChallengeTipRow(
                    name: challenge.opponent.nickname,
                    match: match,
                    outcome: match.theirOutcome,
                    missingText: loc.challenges_hidden,
                  ),
              ],
            ),
    );
  }
}

/// A new challenge for the same friend, while they are still friends.
class _RematchButton extends ConsumerWidget {
  const _RematchButton(this.friendId);

  final String friendId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friends = ref.watch(acceptedFriendsProvider).valueOrNull ?? const [];
    if (!friends.any((friend) => friend.profile.id == friendId)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: FilledButton.icon(
        onPressed: () => context.pushNamed(
          'newChallengeFor',
          pathParameters: {'friendId': friendId},
        ),
        icon: const Icon(Icons.replay),
        label: Text(AppLocalizations.of(context)!.challenges_rematch),
      ),
    );
  }
}

/// The two sides with their points, and how the challenge stands.
class _Header extends ConsumerWidget {
  const _Header({required this.challenge, required this.now});

  final Challenge challenge;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final me = ref.watch(profileProvider(null)).valueOrNull?.profile;
    final (:won, :draw, :lost) = challenge.record;
    final style = challenge.style;
    final sides = ScoreboardSides(
      left: _Side(
        profile: me,
        name: loc.challenges_you,
        otherId: challenge.opponent.id,
      ),
      right: _Side(
        profile: challenge.opponent,
        name: challenge.opponent.nickname,
        otherId: me?.id ?? '',
      ),
      score: challenge.canTipAt(now) ? null : loc.challengeScore(challenge),
    );
    final texts = Builder(
      // The colours of the text are those of the box around it.
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return Column(
          spacing: 6,
          children: [
            Text(
              loc.challengeStatus(challenge, now),
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            if (won + draw + lost > 0)
              Text(
                loc.challenges_record(won, draw, lost),
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
            if (challenge.status == ChallengeStatus.finished)
              GameReward(game: RewardedGame.challenge, id: challenge.id),
          ],
        );
      },
    );
    // What somebody bought in the shop takes the place of the usual scene.
    final bought = style?.celebration;
    final hasScene = CelebrationScene.has(bought);
    final box = style?.card == null && (bought == null || hasScene)
        ? ScoreboardPanel(
            colors: AppSkin.of(context).style.friendScene,
            isWon:
                challenge.result == ChallengeResult.won &&
                challenge.giftCelebration == null &&
                !hasScene,
            picture: sides,
            children: [texts],
          )
        : StyledHeroBox(
            card: style?.card,
            celebration: hasScene ? null : bought,
            child: Column(spacing: 12, children: [sides, texts]),
          );
    final scene = switch (challenge.giftCelebration) {
      final gift? => GiftScene(gift),
      null when hasScene => CelebrationScene(bought!),
      null => null,
    };
    if (scene == null) return box;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [scene, box],
    );
  }
}

/// A player in the own shirt. Who has none, stands there with the avatar: a big one
/// against a shirt.
class _Side extends ConsumerWidget {
  const _Side({
    required this.profile,
    required this.name,
    required this.otherId,
  });

  final FriendProfile? profile;
  final String name;

  /// The player on the other side.
  final String otherId;

  static const _shirtWidth = 96.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = this.profile ?? FriendProfile(id: '', nickname: name);
    final shirt = ref.watch(shirtProvider(profile.id)).valueOrNull;
    final isAgainstShirt =
        ref.watch(shirtProvider(otherId)).valueOrNull != null;
    final hasHat = ref.watch(hatProvider(profile.id)).valueOrNull != null;
    // Becomes smaller, and not an oval, beside a score on a small phone.
    final avatar = FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: EdgeInsets.only(top: hasHat ? 36 : 0),
        child: RingedAvatar(profile: profile, radius: 44),
      ),
    );
    return Column(
      spacing: 4,
      children: [
        if (shirt != null)
          Column(
            children: [
              // A hat needs a head.
              if (hasHat)
                Padding(
                  padding: const EdgeInsets.only(top: 26),
                  child: RingedAvatar(profile: profile, radius: 26),
                ),
              ShirtPicture(shirt, name: profile.nickname, width: _shirtWidth),
            ],
          )
        else if (isAgainstShirt)
          SizedBox(
            height: _shirtWidth * 1.07,
            child: Center(child: avatar),
          )
        else
          avatar,
        PlayerName(name),
      ],
    );
  }
}
