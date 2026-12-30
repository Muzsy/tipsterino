import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/challenges/presentation/widgets/challenge_actions.dart';
import 'package:tipsterino/src/features/challenges/presentation/widgets/challenge_tip_row.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/reads_events.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_frame.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/scoreboard.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/ringed_avatar.dart';

import '../../domain/machine_round.dart';
import '../machine_labels.dart';
import '../state/machine_providers.dart';
import '../widgets/machine_games.dart';
import '../widgets/talking_machine_scene.dart';

/// Matches against the machine: tipping, then both sides. Those of the week with
/// the user's other games below, or one game on chosen matches.
class MachineScreen extends ConsumerStatefulWidget {
  const MachineScreen({super.key, this.gameId});

  /// Null for the round of the week.
  final String? gameId;

  @override
  ConsumerState<MachineScreen> createState() => _MachineScreenState();
}

class _MachineScreenState extends ConsumerState<MachineScreen> {
  /// Tips that are not sent yet.
  final ChallengeTips _changes = {};
  bool _isSending = false;

  ProviderOrFamily get _provider =>
      widget.gameId == null ? machineRoundProvider : machineGamesProvider;

  Future<void> _refresh() async {
    try {
      ref
        ..invalidate(machineRoundProvider)
        ..invalidate(machineGamesProvider);
      await (widget.gameId == null
          ? ref.read(machineRoundProvider.future)
          : ref.read(machineGamesProvider.future));
    } catch (_) {
      // The last known state stays on screen.
    }
  }

  Future<void> _submit(MachineRound round, ChallengeTips tips) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isSending = true);
    String message;
    try {
      final isSaved = await ref
          .read(machineRepositoryProvider)!
          .submitTips(round.id, tips);
      if (isSaved) _changes.clear();
      message = isSaved ? loc.challenges_saved : loc.machine_error_closed;
    } catch (error) {
      debugPrint('Sending the tips against the machine failed: $error');
      message = loc.unknown_error_try_again;
    }
    if (!mounted) return;
    ref.invalidate(_provider);
    setState(() => _isSending = false);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final gameId = widget.gameId;
    final AsyncValue<MachineRound?> state = gameId == null
        ? ref.watch(machineRoundProvider)
        : ref
              .watch(machineGamesProvider)
              .whenData(
                (games) => games.where((game) => game.id == gameId).firstOrNull,
              );
    final round = state.valueOrNull;
    final hasGames = gameId == null && ref.watch(machineGamesEnabledProvider);
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    return ReadsEvents(
      isShown: (event) => event.isMachine && event.machineGameId == gameId,
      child: Scaffold(
        appBar: AppBar(title: Text(loc.machine_title)),
        bottomNavigationBar: round != null && round.isOpenAt(now)
            ? _actions(loc, round)
            : null,
        body: round != null || hasGames && state.hasValue
            ? RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (round != null) ...[
                      _Header(round: round, now: now),
                      const SizedBox(height: 8),
                      for (final match in round.matches)
                        _match(loc, round, match, now),
                    ] else
                      Text(loc.machine_none),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        loc.machine_rules,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    if (hasGames) const MachineGames(),
                  ],
                ),
              )
            : state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : state.hasError
            ? MessageView.error(
                text: loc.machine_load_error,
                onRetry: () => ref.invalidate(_provider),
              )
            : MessageView(
                text: gameId == null
                    ? loc.machine_none
                    : loc.machine_game_not_found,
              ),
      ),
    );
  }

  Widget _actions(AppLocalizations loc, MachineRound round) {
    final tips = {
      for (final match in round.matches)
        match.fixtureId: ?_changes[match.fixtureId] ?? match.myOutcome,
    };
    final missing = round.matches.length - tips.length;
    return ChallengeActions(
      text: missing == 0
          ? loc.challenges_deadline(loc.dateTime(round.closesAt))
          : loc.teams_tip_all(missing),
      label: loc.challenges_save,
      onPressed: !_isSending && missing == 0 && _changes.isNotEmpty
          ? () => _submit(round, tips)
          : null,
    );
  }

  Widget _match(
    AppLocalizations loc,
    MachineRound round,
    ChallengeMatch match,
    DateTime now,
  ) {
    final ChallengeMatch(:homeGoals, :awayGoals) = match;
    return MatchFrame(
      linkedFixtureId: match.fixtureId,
      helpedFixtureId: round.isOpenAt(now) ? match.fixtureId : null,
      key: ValueKey(match.fixtureId),
      caption: match.leagueName,
      status: match.isVoid ? loc.tip_status_void : null,
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      center: homeGoals == null || awayGoals == null
          ? loc.time(match.kickoffAt)
          : '$homeGoals–$awayGoals',
      centerNote: loc.day(match.kickoffAt.toLocal()),
      child: round.isOpenAt(now)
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
                ChallengeTipRow(
                  name: loc.machine_name,
                  match: match,
                  outcome: match.theirOutcome,
                  missingText: loc.challenges_hidden,
                ),
              ],
            ),
    );
  }
}

/// The user against the machine, and how the round stands.
class _Header extends ConsumerWidget {
  const _Header({required this.round, required this.now});

  final MachineRound round;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final (:won, :draw, :lost) = round.record;
    final me = ref.watch(profileProvider(null)).valueOrNull?.profile;
    final lines = [loc.play_robot_1, loc.play_robot_2, loc.play_robot_3];
    return ScoreboardPanel(
      colors: AppSkin.of(context).style.machineScene,
      isWon: round.result == ChallengeResult.won,
      picture: SizedBox(
        height: 144,
        child: TalkingMachineScene(
          line: switch (round.result) {
            ChallengeResult.won => loc.machine_says_lost,
            ChallengeResult.lost => loc.machine_says_won,
            ChallengeResult.draw => loc.machine_says_draw,
            null => lines[now.day % lines.length],
          },
          player: RingedAvatar(
            profile: me ?? const FriendProfile(id: '', nickname: ''),
            radius: 42,
          ),
        ),
      ),
      children: [
        Builder(
          // The colours of the text are those of the panel.
          builder: (context) {
            final textTheme = Theme.of(context).textTheme;
            return Column(
              spacing: 6,
              children: [
                if (round.result == null)
                  Text(loc.machine_versus, style: textTheme.titleLarge),
                if (!round.isOpenAt(now))
                  Text(loc.machineScore(round), style: textTheme.headlineSmall),
                Text(
                  loc.machineStatus(round, now),
                  textAlign: TextAlign.center,
                  style: round.result == null
                      ? textTheme.titleSmall
                      : textTheme.titleLarge,
                ),
                if (won + draw + lost > 0)
                  Text(
                    loc.machine_record(won, draw, lost),
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall,
                  ),
                if (round.result != null)
                  GameReward(game: RewardedGame.machine, id: round.id),
              ],
            );
          },
        ),
      ],
    );
  }
}
