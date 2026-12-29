import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/invites/presentation/state/invites_providers.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/cup.dart';
import '../cup_labels.dart';
import '../state/cups_providers.dart';

/// Inviting into a cup: friends with one tap, everybody else by the link.
class CupInviteScreen extends ConsumerStatefulWidget {
  const CupInviteScreen({super.key, required this.cupId});

  final String cupId;

  @override
  ConsumerState<CupInviteScreen> createState() => _CupInviteScreenState();
}

class _CupInviteScreenState extends ConsumerState<CupInviteScreen> {
  final _sending = <String>{};

  void _show(String message) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _invite(String userId) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _sending.add(userId));
    String? answer;
    try {
      answer = await ref
          .read(cupsRepositoryProvider)!
          .invite(widget.cupId, userId);
    } catch (error) {
      debugPrint('Inviting into the cup failed: $error');
    }
    if (!mounted) return;
    ref.invalidate(cupsProvider);
    setState(() => _sending.remove(userId));
    if (answer != 'invited') _show(loc.cupRefusal(answer));
  }

  Future<void> _copy(String link) async {
    final loc = AppLocalizations.of(context)!;
    await Clipboard.setData(ClipboardData(text: link));
    if (mounted) _show(loc.invites_copied);
  }

  Future<void> _share(Cup cup, String link) async {
    final loc = AppLocalizations.of(context)!;
    try {
      await ref.read(shareTextProvider)(
        loc.cups_invite_message(cup.name, link),
      );
    } catch (error) {
      // Not every browser can share.
      debugPrint('Sharing the invite failed: $error');
      if (mounted) await _copy(link);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(cupsProvider);
    final cup = state.valueOrNull
        ?.where((cup) => cup.id == widget.cupId && cup.isOrganiser)
        .firstOrNull;
    final friends = ref.watch(acceptedFriendsProvider).valueOrNull ?? const [];
    final code = cup?.code;
    return Scaffold(
      appBar: AppBar(title: Text(loc.cups_invite)),
      body: cup != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(loc.cups_places(cup.players.length, cup.maxPlayers)),
                SectionTitle(loc.friends_section_friends),
                if (friends.isEmpty) Text(loc.cups_no_friends),
                for (final friend in friends) _friend(loc, cup, friend),
                if (code != null) ...[
                  SectionTitle(loc.teams_invite_link_title),
                  Text(loc.cups_link_intro),
                  const SizedBox(height: 8),
                  SelectableText(inviteLink(code)),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () => _share(cup, inviteLink(code)),
                    icon: const Icon(Icons.share),
                    label: Text(loc.invites_share),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _copy(inviteLink(code)),
                    icon: const Icon(Icons.copy),
                    label: Text(loc.invites_copy),
                  ),
                ],
              ],
            )
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : MessageView(
              text: state.hasError ? loc.cups_load_error : loc.cups_not_found,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(cupsProvider),
            ),
    );
  }

  Widget _friend(AppLocalizations loc, Cup cup, Friendship friend) {
    final id = friend.otherUserId;
    final isIn = cup.players.any((player) => player.profile?.id == id);
    final isInvited = cup.invited.any((profile) => profile.id == id);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ProfileAvatar(profile: friend.profile),
      title: Text(friend.profile.nickname),
      trailing: isIn
          ? Text(loc.cups_invite_player)
          : isInvited
          ? Text(loc.teams_invite_invited)
          : FilledButton(
              onPressed:
                  _sending.contains(id) || !cup.isJoinable || cup.freePlaces < 1
                  ? null
                  : () => _invite(id),
              child: Text(loc.teams_invite_one),
            ),
    );
  }
}
