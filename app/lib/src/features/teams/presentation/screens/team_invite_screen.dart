import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/invites/presentation/state/invites_providers.dart';
import 'package:tipsterino/src/features/invites/presentation/widgets/invite_link_view.dart';

import '../state/teams_providers.dart';

/// The user's own link into the team.
class TeamInviteScreen extends ConsumerWidget {
  const TeamInviteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final team = ref.watch(teamProvider);
    final code = ref.watch(teamInviteCodeProvider);
    return Scaffold(
      appBar: AppBar(title: Text(loc.teams_invite_title)),
      body: switch ((team.valueOrNull, code.valueOrNull)) {
        (final team?, final code?) => InviteLinkView(
          link: inviteLink(code),
          intro: loc.teams_invite_intro(team.freePlaces),
          message: (link) => loc.teams_invite_message(team.name, link),
          replaceLabel: loc.teams_reset_invites,
          replaceQuestion: loc.teams_reset_invites_question,
          replacedText: loc.teams_reset_invites_done,
          onReplace: team.isCaptain
              ? () async {
                  await ref.read(teamsRepositoryProvider)!.resetInvites();
                  ref.invalidate(teamInviteCodeProvider);
                }
              : null,
        ),
        _ when team.isLoading || code.isLoading => const Center(
          child: CircularProgressIndicator(),
        ),
        _ => MessageView(
          text: loc.invites_load_error,
          actionLabel: loc.common_retry,
          onAction: () => ref
            ..invalidate(teamProvider)
            ..invalidate(teamInviteCodeProvider),
        ),
      },
    );
  }
}
