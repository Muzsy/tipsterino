import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/label_value_row.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/events/domain/user_event.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_frame.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';
import 'package:tipsterino/src/shared/widgets/home_button.dart';

import '../../domain/challenge.dart';
import '../challenge_labels.dart';
import '../state/challenges_providers.dart';
import '../widgets/challenge_actions.dart';
import '../widgets/challenge_rules.dart';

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

  /// Seeing the challenge is reading the notices about it.
  Future<void> _markRead(List<UserEvent> events) async {
    final repository = ref.read(userEventsRepositoryProvider);
    try {
      for (final event in events) {
        if (event.challengeId == widget.challengeId) {
          await repository?.markRead(id: event.id);
        }
      }
    } catch (error) {
      // They stay unread until the screen is opened again.
      debugPrint('Marking the notices as read failed: $error');
    }
  }

  @override
  void initState() {
    super.initState();
    ref.listenManual(unreadEventsProvider, (_, next) {
      if (!next.isLoading) _markRead(next.valueOrNull ?? const []);
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(challengeProvider(widget.challengeId));
    final challenge = state.valueOrNull;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();

    return Scaffold(
      appBar: AppBar(
        leading: homeButtonWithoutBack(context),
        title: Text(loc.challenges_one),
      ),
      bottomNavigationBar: challenge != null && challenge.canTipAt(now)
          ? _actions(loc, challenge, now)
          : null,
      body: challenge != null
          ? RefreshIndicator(
              onRefresh: () async {
                try {
                  ref.invalidate(challengeProvider(widget.challengeId));
                  await ref.read(challengeProvider(widget.challengeId).future);
                } catch (_) {
                  // The last known state stays on screen.
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _Header(challenge: challenge, now: now),
                  const SizedBox(height: 8),
                  for (final match in challenge.matches)
                    _match(loc, challenge, match, now),
                  const ChallengeRules(),
                ],
              ),
            )
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.hasError
          ? MessageView(
              text: loc.challenges_load_error,
              actionLabel: loc.common_retry,
              onAction: () =>
                  ref.invalidate(challengeProvider(widget.challengeId)),
            )
          : MessageView(text: loc.challenges_not_found),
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
      key: ValueKey(match.fixtureId),
      leagueName: match.leagueName,
      status: match.isVoid
          ? loc.tip_status_void
          : loc.dateTime(match.kickoffAt),
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      center: homeGoals == null || awayGoals == null
          ? null
          : '$homeGoals–$awayGoals',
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
                _TipRow(
                  name: loc.challenges_you,
                  match: match,
                  outcome: match.myOutcome,
                  missingText: loc.challenges_no_tip,
                ),
                if (challenge.status == ChallengeStatus.accepted ||
                    challenge.status == ChallengeStatus.finished)
                  _TipRow(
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

class _TipRow extends StatelessWidget {
  const _TipRow({
    required this.name,
    required this.match,
    required this.outcome,
    required this.missingText,
  });

  final String name;
  final ChallengeMatch match;
  final BetOutcome? outcome;
  final String missingText;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final outcome = this.outcome;
    return LabelValueRow(
      name,
      outcome == null
          ? missingText
          : match.isDecided
          ? loc.challenges_points(
              loc.outcome(outcome),
              loc.odds(match.pointsFor(outcome)),
            )
          : '${loc.outcome(outcome)} (${loc.odds(match.odds[outcome]!)})',
      isStrong: outcome != null && outcome == match.result,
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
    return HeroBox(
      child: Builder(
        builder: (context) {
          final textTheme = Theme.of(context).textTheme;
          return Column(
            spacing: 8,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Expanded(
                    child: _Side(profile: me, name: loc.challenges_you),
                  ),
                  Text(
                    challenge.canTipAt(now)
                        ? '–'
                        : loc.challengeScore(challenge),
                    style: textTheme.headlineSmall?.copyWith(
                      color: AppSkin.of(context).palette.heroFigure,
                    ),
                  ),
                  Expanded(
                    child: _Side(
                      profile: challenge.opponent,
                      name: challenge.opponent.nickname,
                    ),
                  ),
                ],
              ),
              Text(
                loc.challengeStatus(challenge, now),
                textAlign: TextAlign.center,
                style: textTheme.titleMedium,
              ),
              if (won + draw + lost > 0)
                Text(
                  loc.challenges_record(won, draw, lost),
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({required this.profile, required this.name});

  final FriendProfile? profile;
  final String name;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 4,
    children: [
      ProfileAvatar(
        profile: profile ?? FriendProfile(id: '', nickname: name),
        radius: 28,
      ),
      Text(
        name,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    ],
  );
}
