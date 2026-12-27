import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';

import '../state/invites_providers.dart';
import '../widgets/invite_link_view.dart';

/// The user's own invite link, to send to friends.
class InviteFriendsScreen extends ConsumerWidget {
  const InviteFriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(inviteCodeProvider);
    final code = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(loc.invites_title)),
      body: code != null && !state.hasError
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                InviteLinkView(
                  link: inviteLink(code),
                  intro: loc.invites_intro,
                  message: loc.invites_message,
                  replaceLabel: loc.invites_replace,
                  replaceQuestion: loc.invites_replace_question,
                  replacedText: loc.invites_replaced,
                  onReplace: () async {
                    await ref.read(invitesRepositoryProvider)!.replaceCode();
                    ref.invalidate(inviteCodeProvider);
                  },
                ),
              ],
            )
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : MessageView(
              text: loc.invites_load_error,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(inviteCodeProvider),
            ),
    );
  }
}
