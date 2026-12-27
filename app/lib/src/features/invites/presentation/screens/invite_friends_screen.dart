import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/friend_search.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../state/invites_providers.dart';
import '../widgets/invite_link_view.dart';

/// Getting friends: players found by name, and the user's own link for those
/// without an account.
class InviteFriendsScreen extends StatelessWidget {
  const InviteFriendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(loc.invites_title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionTitle(loc.friends_search_title),
          Text(loc.friends_search_intro),
          const SizedBox(height: 16),
          const FriendSearch(),
          const SizedBox(height: 16),
          SectionTitle(loc.teams_invite_link_title),
          const _Link(),
        ],
      ),
    );
  }
}

class _Link extends ConsumerWidget {
  const _Link();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(inviteCodeProvider);
    final code = state.valueOrNull;
    if (code != null && !state.hasError) {
      return InviteLinkView(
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
      );
    }
    if (state.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return LoadErrorCard(
      text: loc.invites_load_error,
      onRetry: () => ref.invalidate(inviteCodeProvider),
    );
  }
}
