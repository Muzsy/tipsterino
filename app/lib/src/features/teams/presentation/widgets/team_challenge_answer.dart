import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/shop/shop.dart';

import '../../domain/team_challenge.dart';
import '../state/teams_providers.dart';
import '../team_labels.dart';

/// Another team that wants to play the next match, with the two answers.
class TeamChallengeCard extends ConsumerStatefulWidget {
  const TeamChallengeCard({
    super.key,
    required this.id,
    required this.team,
    required this.minMembers,
  });

  final String id;
  final RivalTeam team;
  final int minMembers;

  @override
  ConsumerState<TeamChallengeCard> createState() => _TeamChallengeCardState();
}

class _TeamChallengeCardState extends ConsumerState<TeamChallengeCard> {
  bool _isSending = false;

  Future<void> _answer({required bool accept}) async {
    final loc = AppLocalizations.of(context)!;
    // An answered challenge goes off the screen, and these buttons with it.
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSending = true);
    String? answer;
    try {
      answer = await ref
          .read(teamsRepositoryProvider)!
          .answerChallenge(widget.id, accept: accept);
    } catch (error) {
      debugPrint('Answering the team challenge failed: $error');
    }
    if (mounted) setState(() => _isSending = false);
    if (answer != null) {
      container
        ..invalidate(teamChallengesProvider)
        ..invalidate(challengeableTeamsProvider);
    }
    if (answer == 'accepted' || answer == 'declined') return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            loc.challengeRefusal(answer ?? '', minMembers: widget.minMembers),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: TeamCrest(widget.team.crest, size: 40, isOnCard: true),
            title: Text(loc.teams_rival_challenged(widget.team.name)),
            subtitle: Text(loc.rivalInfo(widget.team)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: _isSending ? null : () => _answer(accept: true),
                  child: Text(loc.teams_rival_accept),
                ),
                OutlinedButton(
                  onPressed: _isSending ? null : () => _answer(accept: false),
                  child: Text(loc.teams_not_now),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
