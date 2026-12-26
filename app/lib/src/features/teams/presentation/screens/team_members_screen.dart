import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/safety/data/safety_repository.dart';
import 'package:tipsterino/src/features/safety/presentation/safety_actions.dart';

import '../../data/teams_repository.dart';
import '../../domain/team.dart';
import '../state/teams_providers.dart';
import '../widgets/ask_dialogs.dart';

/// Who is in the team, leaving it, and what the captain can do.
class TeamMembersScreen extends ConsumerStatefulWidget {
  const TeamMembersScreen({super.key});

  @override
  ConsumerState<TeamMembersScreen> createState() => _TeamMembersScreenState();
}

class _TeamMembersScreenState extends ConsumerState<TeamMembersScreen> {
  bool _isBusy = false;

  /// Returns whether it was done.
  Future<bool> _run(
    Future<bool> Function(TeamsRepository repository) action,
  ) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isBusy = true);
    var isDone = false;
    try {
      isDone = await action(ref.read(teamsRepositoryProvider)!);
    } catch (error) {
      debugPrint('Changing the team failed: $error');
    }
    if (!mounted) return isDone;
    ref
      ..invalidate(teamProvider)
      ..invalidate(teamMatchProvider);
    setState(() => _isBusy = false);
    if (!isDone) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(loc.unknown_error_try_again)));
    }
    return isDone;
  }

  Future<void> _rename(Team team) async {
    final loc = AppLocalizations.of(context)!;
    final name = await askTeamName(
      context,
      action: loc.teams_rename,
      initial: team.name,
    );
    if (name == null || !mounted) return;
    await _run((repository) => repository.rename(name));
  }

  Future<void> _leave(Team team) async {
    final loc = AppLocalizations.of(context)!;
    final isSure = await askToConfirm(
      context,
      question: team.members.length == 1
          ? loc.teams_leave_last_question
          : loc.teams_leave_question,
      action: loc.teams_leave,
    );
    if (!isSure || !mounted) return;
    final hasLeft = await _run((repository) async {
      await repository.leave();
      return true;
    });
    if (hasLeft && mounted) context.goNamed('team');
  }

  Future<void> _handOver(TeamMember member, String name) async {
    final loc = AppLocalizations.of(context)!;
    final isSure = await askToConfirm(
      context,
      question: loc.teams_hand_over_question(name),
      action: loc.teams_hand_over,
    );
    if (!isSure || !mounted) return;
    await _run((repository) => repository.handOver(member.id));
  }

  Future<void> _remove(TeamMember member, String name) async {
    final loc = AppLocalizations.of(context)!;
    final isSure = await askToConfirm(
      context,
      question: loc.teams_remove_question(name),
      action: loc.teams_remove,
    );
    if (!isSure || !mounted) return;
    await _run((repository) => repository.remove(member.id));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(teamProvider);
    final team = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(loc.teams_members)),
      body: team != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final member in team.members) _member(loc, team, member),
                const SizedBox(height: 16),
                if (team.isCaptain)
                  OutlinedButton(
                    onPressed: _isBusy ? null : () => _rename(team),
                    child: Text(loc.teams_rename),
                  )
                else
                  TextButton(
                    onPressed: () => reportContent(
                      context,
                      target: ReportTarget.team,
                      targetId: team.id,
                    ),
                    child: Text(loc.safety_report_team),
                  ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _isBusy ? null : () => _leave(team),
                  child: Text(loc.teams_leave),
                ),
              ],
            )
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : MessageView(
              text: loc.teams_load_error,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(teamProvider),
            ),
    );
  }

  Widget _member(AppLocalizations loc, Team team, TeamMember member) {
    final profile = member.profile;
    final name = profile?.nickname ?? loc.teams_hidden_member;
    final notes = [
      if (member.isCaptain) loc.teams_captain,
      if (member.isResting) loc.teams_resting,
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: ProfileAvatar(
          profile: profile ?? const FriendProfile(id: '', nickname: ''),
        ),
        title: Text(member.isMe ? loc.teams_me(name) : name),
        subtitle: notes.isEmpty ? null : Text(notes.join(', ')),
        onTap: profile == null || member.isMe
            ? null
            : () => context.pushNamed(
                'userProfile',
                pathParameters: {'userId': profile.id},
              ),
        trailing: !team.isCaptain || member.isMe
            ? null
            : PopupMenuButton<VoidCallback>(
                enabled: !_isBusy,
                tooltip: loc.teams_member_menu(name),
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: () => _handOver(member, name),
                    child: Text(loc.teams_hand_over),
                  ),
                  PopupMenuItem(
                    value: () => _remove(member, name),
                    child: Text(loc.teams_remove),
                  ),
                ],
              ),
      ),
    );
  }
}
