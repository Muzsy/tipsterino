import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';

import '../../domain/team_challenge.dart';
import '../state/teams_providers.dart';
import '../team_labels.dart';
import '../widgets/team_challenge_answer.dart';

/// The teams that can be challenged to the next weekly match.
class TeamOpponentsScreen extends ConsumerStatefulWidget {
  const TeamOpponentsScreen({super.key});

  @override
  ConsumerState<TeamOpponentsScreen> createState() =>
      _TeamOpponentsScreenState();
}

class _TeamOpponentsScreenState extends ConsumerState<TeamOpponentsScreen> {
  bool _isBusy = false;

  void _refresh() => ref
    ..invalidate(teamChallengesProvider)
    ..invalidate(challengeableTeamsProvider);

  /// [action] returns why it was not done, or null.
  Future<void> _run(Future<String?> Function() action, int minMembers) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isBusy = true);
    String? reason;
    try {
      reason = await action();
    } catch (error) {
      debugPrint('Choosing an opponent failed: $error');
      reason = '';
    }
    if (!mounted) return;
    _refresh();
    setState(() => _isBusy = false);
    if (reason == null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(loc.challengeRefusal(reason, minMembers: minMembers)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final repository = ref.watch(teamsRepositoryProvider);
    final isCaptain = ref.watch(teamProvider).valueOrNull?.isCaptain ?? false;
    final state = ref.watch(teamChallengesProvider);
    final challenges = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(loc.teams_rival_list)),
      body: challenges != null && repository != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final (:id, :team) in challenges.received)
                  TeamChallengeCard(
                    key: ValueKey(id),
                    id: id,
                    team: team,
                    minMembers: challenges.minMembers,
                  ),
                if (!challenges.isBigEnough)
                  Text(loc.teams_rival_too_small(challenges.minMembers))
                else if (challenges.opponent case final opponent?) ...[
                  Text(loc.teams_rival_has_opponent),
                  const SizedBox(height: 8),
                  RivalTile(opponent),
                ] else ...[
                  Text(switch (challenges.opensAt) {
                    final time? => loc.teams_rival_until(loc.dateTime(time)),
                    null => loc.teams_rival_until_start,
                  }),
                  const SizedBox(height: 8),
                  ..._teams(loc, challenges, (teamId) {
                    _run(
                      () => repository.challenge(teamId),
                      challenges.minMembers,
                    );
                  }),
                ],
                if (isCaptain) ...[
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(loc.teams_rival_listed),
                    subtitle: Text(loc.teams_rival_listed_hint),
                    value: challenges.isListed,
                    onChanged: _isBusy
                        ? null
                        : (value) => _run(
                            () async =>
                                await repository.setListed(value) ? null : '',
                            challenges.minMembers,
                          ),
                  ),
                ],
              ],
            )
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.hasError
          ? MessageView.error(
              text: loc.teams_rival_load_error,
              onRetry: _refresh,
            )
          : MessageView(
              text: loc.teams_unavailable,
              actionLabel: loc.common_retry,
              onAction: _refresh,
            ),
    );
  }

  List<Widget> _teams(
    AppLocalizations loc,
    TeamChallenges challenges,
    void Function(String teamId) onChallenge,
  ) {
    final state = ref.watch(challengeableTeamsProvider);
    return switch (state.valueOrNull) {
      null when state.isLoading => const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
      null => [LoadErrorCard(onRetry: _refresh)],
      [] => [Text(loc.teams_rival_empty)],
      final teams => [
        for (final ChallengeableTeam(:team, :isChallenged) in teams)
          RivalTile(
            team,
            key: ValueKey(team.id),
            trailing: FilledButton(
              onPressed: _isBusy || isChallenged
                  ? null
                  : () => onChallenge(team.id),
              child: Text(
                isChallenged ? loc.teams_rival_sent : loc.teams_rival_challenge,
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          loc.teams_rival_limit(challenges.maxOpen),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    };
  }
}

/// Another team: its crest, name, size and results.
class RivalTile extends StatelessWidget {
  const RivalTile(this.team, {super.key, this.trailing});

  final RivalTeam team;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: TeamCrest(team.crest, size: 40, isOnCard: true),
      title: Text(team.name),
      subtitle: Text(AppLocalizations.of(context)!.rivalInfo(team)),
      trailing: trailing,
    ),
  );
}
