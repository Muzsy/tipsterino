import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_providers.dart';
import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/visit_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/chat/providers/chat_providers.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/events/domain/user_event.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/card_battle/presentation/state/card_battle_providers.dart';
import 'package:tipsterino/src/features/more_less/presentation/state/more_less_providers.dart';
import 'package:tipsterino/src/features/penalty/presentation/state/penalty_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/state/level_looks_providers.dart';
import 'package:tipsterino/src/features/teams/domain/team_invitation.dart';
import 'package:tipsterino/src/features/teams/presentation/team_labels.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../state/news_provider.dart';
import '../state/push_provider.dart';

/// Shows a short notice above any screen when a message, a friend request,
/// an invitation into a team or news of a challenge or of the team arrives. What
/// was already there at the start is only counted in the menu. A conversation is
/// announced once, until its messages are read.
class NoticeHost extends ConsumerStatefulWidget {
  const NoticeHost({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  static const duration = Duration(seconds: 6);

  /// Of an invitation that somebody is waiting behind.
  static const longDuration = Duration(seconds: 20);

  @override
  ConsumerState<NoticeHost> createState() => _NoticeHostState();
}

class _NoticeHostState extends ConsumerState<NoticeHost> {
  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<String> _openedPaths;
  Timer? _timer;
  _Notice? _notice;

  // What the signed-in user already knows about. Null until it is loaded.
  Map<String, int>? _messages;
  Set<String>? _requesters;
  DateTime? _latestEvent;
  int? _teamMessages;
  Set<String>? _teamInvitations;

  @override
  void initState() {
    super.initState();
    // A sleeping phone or browser tab may lose the connection without noticing.
    _lifecycle = AppLifecycleListener(
      onShow: () => ref
        ..invalidate(unreadMessageCountsProvider)
        ..invalidate(incomingFriendRequestsProvider)
        ..invalidate(unreadEventsProvider)
        ..invalidate(unreadTeamMessagesProvider)
        ..invalidate(teamInvitationsProvider)
        ..invalidate(visitProvider)
        ..invalidate(presenceProvider)
        ..invalidate(penaltyDuelsProvider)
        ..invalidate(footballQuizGamesProvider)
        ..invalidate(moreLessGamesProvider)
        ..invalidate(cardBattlesProvider)
        ..invalidate(lookLoaderProvider)
        ..invalidate(pushProvider),
    );
    widget.router.routerDelegate.addListener(_onPage);
    // Taps on the notifications of the browser.
    _openedPaths = ref.read(pushBrowserProvider).openedPaths.listen((path) {
      if (widget.router.state.uri.path == path) return;
      _close();
      widget.router.push(path);
    });
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_onPage);
    _lifecycle.dispose();
    _openedPaths.cancel();
    _timer?.cancel();
    super.dispose();
  }

  void _forgetUser() {
    _messages = null;
    _requesters = null;
    _latestEvent = null;
    _teamMessages = null;
    _teamInvitations = null;
    _close();
  }

  void _close() {
    _timer?.cancel();
    if (_notice != null) setState(() => _notice = null);
  }

  /// What the notice is about may be opened in another way too.
  void _onPage() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && widget.router.state.uri.path == _notice?.path) _close();
  });

  /// Shows a notice that opens [path], unless the user is already there.
  void _show(
    String path,
    String text, {
    Duration duration = NoticeHost.duration,
  }) {
    if (widget.router.state.uri.path == path) return;
    _timer?.cancel();
    _timer = Timer(duration, _close);
    setState(() => _notice = _Notice(path, text));
  }

  Future<void> _onMessages(Map<String, int> counts) async {
    final known = _messages;
    _messages = counts;
    if (known == null) return;
    final sender = counts.keys
        .where((id) => counts[id]! > 0 && (known[id] ?? 0) == 0)
        .firstOrNull;
    if (sender == null) return;

    final userId = ref.read(currentUserIdProvider);
    FriendProfile? profile;
    try {
      profile = await ref.read(friendsRepositoryProvider).fetchProfile(sender);
    } catch (error) {
      debugPrint('Loading the sender of a message failed: $error');
    }
    if (!mounted || ref.read(currentUserIdProvider) != userId) return;
    final loc = AppLocalizations.of(context)!;
    _show(
      '/chat/$sender',
      profile == null
          ? loc.friends_unread(counts[sender]!)
          : loc.notice_message(profile.nickname),
    );
  }

  void _onRequests(List<Friendship> pending) {
    final known = _requesters;
    final requests = receivedRequests(pending);
    _requesters = {for (final request in requests) request.otherUserId};
    if (known == null) return;
    final request = requests
        .where((request) => !known.contains(request.otherUserId))
        .firstOrNull;
    if (request == null) return;
    _show(
      '/friends',
      AppLocalizations.of(
        context,
      )!.notice_friend_request(request.profile.nickname),
    );
  }

  void _onTeamMessages(int count) {
    final known = _teamMessages;
    _teamMessages = count;
    if (known != 0 || count == 0) return;
    _show('/team/chat', AppLocalizations.of(context)!.notice_team_message);
  }

  void _onTeamInvitations(List<TeamInvitation> invitations) {
    final known = _teamInvitations;
    // By time too: somebody may invite again after the first one ended.
    String key(TeamInvitation invitation) =>
        '${invitation.id} ${invitation.createdAt}';
    _teamInvitations = {...invitations.map(key)};
    if (known == null) return;
    final invitation = invitations
        .where((invitation) => !known.contains(key(invitation)))
        .firstOrNull;
    if (invitation == null) return;
    _show(
      '/team',
      AppLocalizations.of(
        context,
      )!.teams_invitation(invitation.inviter.nickname, invitation.teamName),
    );
  }

  void _onEvents(List<UserEvent> events) {
    final known = _latestEvent;
    // By time, because the list may be cut off at its older end.
    final latest = events.firstOrNull?.createdAt;
    if (known == null) {
      _latestEvent = latest ?? DateTime.utc(0);
      return;
    }
    if (latest == null || !latest.isAfter(known)) return;
    _latestEvent = latest;
    final event = events
        .where((event) => event.createdAt.isAfter(known))
        .where(
          (event) =>
              event.challengeId != null ||
              event.penaltyId != null ||
              event.moreLessId != null ||
              event.footballQuizId != null ||
              event.cardBattleId != null ||
              event.isTeam ||
              event.cupId != null ||
              event.newPlayerName != null,
        )
        .firstOrNull;
    if (event == null) return;
    final loc = AppLocalizations.of(context)!;
    if (event.isTeam) {
      ref
        ..invalidate(teamProvider)
        ..invalidate(teamMatchProvider)
        ..invalidate(teamChallengesProvider)
        ..invalidate(challengeableTeamsProvider);
      _show('/team', loc.teamEvent(event));
      return;
    }
    if (event.penaltyId case final penaltyId?) {
      ref.invalidate(penaltyDuelsProvider);
      _show(
        '/penalty/$penaltyId',
        loc.event_penalty_body(event.code ?? ''),
        duration: event.code == 'invited_live'
            ? NoticeHost.longDuration
            : NoticeHost.duration,
      );
      return;
    }
    if (event.footballQuizId case final gameId?) {
      ref.invalidate(footballQuizGamesProvider);
      _show(
        '/football-quiz/$gameId',
        loc.event_football_quiz_body(event.code ?? ''),
      );
      return;
    }
    if (event.moreLessId case final gameId?) {
      ref.invalidate(moreLessGamesProvider);
      _show(
        '/more-less/$gameId',
        loc.event_more_less_body(event.code ?? ''),
        duration: event.code == 'invited_live'
            ? NoticeHost.longDuration
            : NoticeHost.duration,
      );
      return;
    }
    if (event.cardBattleId case final battleId?) {
      ref.invalidate(cardBattlesProvider);
      _show(
        '/card-battle/$battleId',
        loc.event_card_battle_body(event.code ?? ''),
        duration: event.code == 'invited_live'
            ? NoticeHost.longDuration
            : NoticeHost.duration,
      );
      return;
    }
    if (event.cupId case final cupId?) {
      ref.invalidate(cupsProvider);
      final name = event.payload?['cup_name'] ?? loc.cups_one;
      _show(
        '/cups/$cupId',
        '$name: ${loc.event_cup_body(event.code ?? '', '${event.amount ?? 0}')}',
      );
      return;
    }
    if (event.newPlayerName case final nickname?) {
      _show('/events', loc.event_new_player_body(nickname));
      return;
    }
    // The challenge changed too, wherever it is on screen.
    ref
      ..invalidate(challengesProvider)
      ..invalidate(challengeProvider);
    _show(
      '/challenges/${event.challengeId}',
      loc.event_challenge_body(event.code ?? '', '${event.amount ?? 0}'),
    );
  }

  /// Passes on loaded values only: while loading, the last one may still belong
  /// to another user.
  void _listen<T>(
    ProviderListenable<AsyncValue<T>> provider,
    void Function(T value) onValue,
  ) => ref.listen(provider, (_, next) {
    if (next case AsyncData(:final value, isLoading: false)) onValue(value);
  });

  @override
  Widget build(BuildContext context) {
    ref.listen(currentUserIdProvider, (_, _) => _forgetUser());
    _listen(unreadMessageCountsProvider, _onMessages);
    _listen(incomingFriendRequestsProvider, _onRequests);
    _listen(unreadEventsProvider, _onEvents);
    _listen(unreadTeamMessagesProvider, _onTeamMessages);
    _listen(teamInvitationsProvider, _onTeamInvitations);
    ref.listen(pushProvider, (_, _) {});
    ref.listen(visitProvider, (_, _) {});
    ref.listen(presenceProvider, (_, _) {});

    final notice = _notice;
    return Stack(
      children: [
        widget.child,
        if (notice != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Center(
                child: _NoticeCard(
                  text: notice.text,
                  onOpen: () {
                    _close();
                    widget.router.push(notice.path);
                  },
                  onClose: _close,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Notice {
  const _Notice(this.path, this.text);

  final String path;
  final String text;
}

/// At the top, because at the bottom it would cover the text field of a chat.
class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.text,
    required this.onOpen,
    required this.onClose,
  });

  final String text;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final palette = skin.palette;
    return Container(
      constraints: const BoxConstraints(maxWidth: 480),
      margin: const EdgeInsets.all(8),
      child: Material(
        color: palette.ink,
        elevation: 6,
        borderRadius: skin.controlRadius,
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                button: true,
                child: InkWell(
                  onTap: onOpen,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.titleSmall?.copyWith(color: palette.ground),
                    ),
                  ),
                ),
              ),
            ),
            // Without a tooltip, which needs the navigator above it.
            IconButton(
              onPressed: onClose,
              icon: Icon(
                Icons.close,
                color: palette.ground,
                semanticLabel: AppLocalizations.of(context)!.notice_close,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
