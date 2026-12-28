import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/medals_card.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badges_card.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/data/friends_repository.dart';
import 'package:tipsterino/src/features/friends/presentation/friend_error_text.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/safety/data/safety_repository.dart';
import 'package:tipsterino/src/features/safety/presentation/safety_actions.dart';

import '../../domain/user_profile.dart';
import '../state/profile_providers.dart';
import '../widgets/level_chip.dart';
import '../widgets/level_frame.dart';
import '../widgets/stats_card.dart';

/// The profile of another user.
class UserProfileScreen extends ConsumerStatefulWidget {
  const UserProfileScreen({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends ConsumerState<UserProfileScreen> {
  bool _isBusy = false;

  Future<void> _run(
    Future<void> Function(FriendsRepository repository, String myId) action,
  ) async {
    final myId = ref.read(currentUserIdProvider);
    if (myId == null) return;
    setState(() => _isBusy = true);
    try {
      await action(ref.read(friendsRepositoryProvider), myId);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.friendError(error)),
        ),
      );
    }
    if (!mounted) return;
    // After an error too: the other user may have acted in the meantime.
    ref.invalidate(profileProvider(widget.userId));
    ref.invalidate(friendSearchResultsProvider);
    setState(() => _isBusy = false);
  }

  Widget? _friendButton(AppLocalizations loc, ProfileRelation relation) {
    final (icon, label, action) = switch (relation) {
      ProfileRelation.self => (null, '', null),
      ProfileRelation.friend => (
        Icons.chat_outlined,
        loc.friends_open_chat,
        () => context.pushNamed(
          'chat',
          pathParameters: {'friendId': widget.userId},
        ),
      ),
      ProfileRelation.none => (
        Icons.person_add_outlined,
        loc.friends_send_request,
        () => _run(
          (friends, myId) => friends.sendFriendRequest(
            currentUserId: myId,
            targetUserId: widget.userId,
          ),
        ),
      ),
      ProfileRelation.requestReceived => (
        Icons.check,
        loc.friends_accept,
        () => _run(
          (friends, myId) => friends.respondToFriendRequest(
            currentUserId: myId,
            requesterId: widget.userId,
            accept: true,
          ),
        ),
      ),
      ProfileRelation.requestSent => (
        Icons.schedule,
        loc.friends_status_request_sent,
        null,
      ),
    };
    if (icon == null) return null;
    return FilledButton.icon(
      onPressed: _isBusy ? null : action,
      icon: Icon(icon),
      label: Text(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(profileProvider(widget.userId));
    final profile = state.valueOrNull;
    final friendButton = profile == null
        ? null
        : _friendButton(loc, profile.relation);

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.profileTab),
        actions: [
          if (profile != null && profile.relation != ProfileRelation.self)
            PopupMenuButton<VoidCallback>(
              tooltip: loc.safety_menu,
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => reportContent(
                    context,
                    target: ReportTarget.profile,
                    targetId: widget.userId,
                  ),
                  child: Text(loc.safety_report_profile),
                ),
                PopupMenuItem(
                  value: () async {
                    final blocked = await confirmAndBlockUser(
                      context,
                      ref,
                      profile.profile,
                    );
                    if (blocked && mounted) {
                      ref.invalidate(profileProvider(widget.userId));
                    }
                  },
                  child: Text(loc.safety_block),
                ),
              ],
            ),
        ],
      ),
      body: profile != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Column(
                  spacing: 8,
                  children: [
                    LevelFrame(
                      level: profile.level,
                      child: ProfileAvatar(
                        profile: profile.profile,
                        radius: 40,
                      ),
                    ),
                    Text(
                      profile.profile.nickname,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (profile.level case final level?) LevelChip(level),
                    ?friendButton,
                    if (profile.relation == ProfileRelation.friend)
                      OutlinedButton.icon(
                        onPressed: () => context.pushNamed(
                          'newChallengeFor',
                          pathParameters: {'friendId': widget.userId},
                        ),
                        icon: const Icon(Icons.sports_score),
                        label: Text(loc.challenges_start),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                StatsCard(profile: profile),
                MedalsCard(userId: widget.userId),
                BadgesCard(userId: widget.userId),
              ],
            )
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.hasError
          ? MessageView(
              text: loc.profile_load_error,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(profileProvider(widget.userId)),
            )
          : MessageView(text: loc.profile_unavailable),
    );
  }
}
