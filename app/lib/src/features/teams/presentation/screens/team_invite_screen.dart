import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/invites/presentation/state/invites_providers.dart';
import 'package:tipsterino/src/features/invites/presentation/widgets/invite_link_view.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/team.dart';
import '../../domain/team_invitation.dart';
import '../state/teams_providers.dart';
import '../team_labels.dart';

/// Inviting into the team: friends with one tap, any player found by name, and
/// at the end the link for those without an account.
class TeamInviteScreen extends ConsumerStatefulWidget {
  const TeamInviteScreen({super.key});

  @override
  ConsumerState<TeamInviteScreen> createState() => _TeamInviteScreenState();
}

class _TeamInviteScreenState extends ConsumerState<TeamInviteScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _search = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      // The server gives nothing for a single character.
      final search = value.trim();
      setState(() => _search = search.length < 2 ? '' : search);
    });
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() => _search = '');
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(teamProvider);
    final team = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(loc.teams_invite_title)),
      body: team != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(loc.teams_invite_intro(team.freePlaces)),
                const SizedBox(height: 16),
                TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  onChanged: _onChanged,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: loc.friends_search_placeholder,
                    suffixIcon: _search.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            tooltip: loc.friends_search_clear,
                            onPressed: _clear,
                          ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                if (_search.isEmpty) SectionTitle(loc.friends_section_friends),
                _Invitees(search: _search, hasPlace: team.freePlaces > 0),
                const SizedBox(height: 16),
                SectionTitle(loc.teams_invite_link_title),
                _Link(team: team),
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
}

/// The friends, or the players that the search found.
class _Invitees extends ConsumerWidget {
  const _Invitees({required this.search, required this.hasPlace});

  final String search;
  final bool hasPlace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(teamInviteesProvider(search));
    return switch (state.valueOrNull) {
      null when state.isLoading => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      null => LoadErrorCard(
        onRetry: () => ref.invalidate(teamInviteesProvider(search)),
      ),
      [] => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          search.isEmpty
              ? loc.teams_invite_no_friends
              : loc.friends_search_no_results,
        ),
      ),
      final invitees => Column(
        children: [
          for (final invitee in invitees)
            _InviteeRow(
              key: ValueKey(invitee.profile.id),
              invitee: invitee,
              hasPlace: hasPlace,
            ),
        ],
      ),
    };
  }
}

class _InviteeRow extends ConsumerStatefulWidget {
  const _InviteeRow({super.key, required this.invitee, required this.hasPlace});

  final TeamInvitee invitee;
  final bool hasPlace;

  @override
  ConsumerState<_InviteeRow> createState() => _InviteeRowState();
}

class _InviteeRowState extends ConsumerState<_InviteeRow> {
  bool _isSending = false;

  Future<void> _invite() async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSending = true);
    String? message;
    try {
      final reason = await ref
          .read(teamsRepositoryProvider)!
          .invite(widget.invitee.profile.id);
      message = switch (reason) {
        null => null,
        'rate_limited' => loc.teams_invite_rate_limited,
        _ => loc.teamRefusal(reason),
      };
    } catch (error) {
      debugPrint('Inviting into the team failed: $error');
      message = loc.unknown_error_try_again;
    }
    if (!mounted) return;
    ref.invalidate(teamInviteesProvider);
    setState(() => _isSending = false);
    if (message == null) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final TeamInvitee(:profile, :state) = widget.invitee;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ProfileAvatar(profile: profile),
      title: Text(profile.nickname),
      onTap: () => context.pushNamed(
        'userProfile',
        pathParameters: {'userId': profile.id},
      ),
      trailing: switch (state) {
        TeamInviteeState.free => FilledButton(
          onPressed: _isSending || !widget.hasPlace ? null : _invite,
          child: Text(loc.teams_invite_one),
        ),
        TeamInviteeState.invited => Text(loc.teams_invite_invited),
        TeamInviteeState.member => Text(loc.teams_invite_member),
        TeamInviteeState.unavailable => Text(loc.teams_invite_unavailable),
      },
    );
  }
}

/// The user's own link into the team.
class _Link extends ConsumerWidget {
  const _Link({required this.team});

  final Team team;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(teamInviteCodeProvider);
    final code = state.valueOrNull;
    if (code == null) {
      return state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : LoadErrorCard(
              onRetry: () => ref.invalidate(teamInviteCodeProvider),
            );
    }
    return InviteLinkView(
      link: inviteLink(code),
      intro: loc.teams_invite_link_intro,
      message: (link) => loc.teams_invite_message(team.name, link),
      isMain: false,
      replaceLabel: loc.teams_reset_invites,
      replaceQuestion: loc.teams_reset_invites_question,
      replacedText: loc.teams_reset_invites_done,
      onReplace: team.isCaptain
          ? () async {
              await ref.read(teamsRepositoryProvider)!.resetInvites();
              ref.invalidate(teamInviteCodeProvider);
            }
          : null,
    );
  }
}
