import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badges_card.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/chat/providers/chat_providers.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/teams/data/team_chat_repository.dart';
import 'package:tipsterino/src/features/teams/domain/team_invitation.dart';
import 'package:tipsterino/src/features/teams/presentation/widgets/team_invitation_answer.dart';
import 'package:tipsterino/src/features/teams/presentation/team_labels.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/not_configured_notice.dart';
import 'package:tipsterino/src/features/events/domain/events_filter.dart';

import '../../application/user_events_provider.dart';
import '../../domain/user_event.dart';
import '../widgets/event_picture.dart';

class EventsInboxScreen extends ConsumerStatefulWidget {
  const EventsInboxScreen({super.key});

  @override
  ConsumerState<EventsInboxScreen> createState() => _EventsInboxScreenState();
}

class _EventsInboxScreenState extends ConsumerState<EventsInboxScreen>
    with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  Timer? _pollingTimer;
  bool _isAppResumed = true;
  static const _pollingInterval = Duration(seconds: 45);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    _isAppResumed =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;
    _startPollingTimer();
    _scrollController.addListener(_handleScroll);
    Future.microtask(() {
      if (!mounted) return;
      ref.read(userEventsProvider.notifier).loadInitial();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _stopPollingTimer();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final extentAfter = _scrollController.position.extentAfter;
    final state = ref.read(userEventsProvider);
    if (extentAfter >= 300) return;
    if (state.isNotConfigured ||
        state.isLoading ||
        state.isLoadingMore ||
        state.isMarkingAllRead ||
        !state.hasMore) {
      return;
    }
    ref.read(userEventsProvider.notifier).loadMore();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(userEventsProvider);
    final notifier = ref.read(userEventsProvider.notifier);
    final theme = Theme.of(context);
    final bodyStyle = theme.textTheme.bodyMedium;
    final filteredItems = state.filteredItems;
    final unreadEvents =
        ref.watch(unreadEventsProvider).valueOrNull ?? const [];
    final showsPeople = state.filter.showsPeople;
    final people = state.isNotConfigured ? const <_InboxRow>[] : _people(loc);
    final unreadSenders = ref.watch(unreadMessageCountsProvider).valueOrNull;
    final unreadInTeam = ref.watch(unreadTeamMessagesProvider).valueOrNull ?? 0;
    final hasUnreadInView =
        filteredItems.any((event) => event.isUnread) ||
        unreadEvents.any(state.filter.matches) ||
        (showsPeople &&
            ((unreadSenders?.isNotEmpty ?? false) || unreadInTeam > 0));
    ref.listen(unreadEventsProvider, (previous, next) {
      if (next case AsyncData(:final value, isLoading: false)) {
        notifier.syncUnread(previous?.valueOrNull ?? const [], value);
      }
    });
    final canMarkAll =
        !state.isNotConfigured && !state.isMarkingAllRead && hasUnreadInView;
    final canRefresh = !state.isNotConfigured && !state.isMarkingAllRead;

    final isEmpty = state.items.isEmpty && people.isEmpty;
    Widget content;
    if (state.isNotConfigured) {
      content = const Center(
        child: NotConfiguredNotice(textAlign: TextAlign.center),
      );
    } else if (state.isLoading && isEmpty) {
      content = const Center(child: CircularProgressIndicator());
    } else if (state.errorMessage != null && isEmpty) {
      content = _buildErrorState(state.errorMessage!, bodyStyle);
    } else if (isEmpty) {
      content = MessageView(
        scene: MessageScene.quiet,
        text: loc.eventsEmptyTitle,
        hint: loc.eventsEmptyBody,
      );
    } else {
      content = _buildList(
        context,
        state,
        _rows(state, showsPeople ? people : const [], loc, notifier),
        loc,
        notifier,
        state.isMarkingAllRead,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.eventsInboxTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: canRefresh ? notifier.refresh : null,
          ),
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: loc.eventsMarkAllReadTooltip,
            onPressed: canMarkAll
                ? () async {
                    final result = await _markAllRead(notifier);
                    if (!context.mounted) {
                      return;
                    }
                    final messenger = ScaffoldMessenger.of(context);
                    if (result.failed == 0) {
                      messenger.showSnackBar(
                        SnackBar(content: Text(loc.eventsMarkAllReadSuccess)),
                      );
                    } else {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            loc.eventsMarkAllReadPartial(
                              result.succeeded,
                              result.failed,
                            ),
                          ),
                        ),
                      );
                    }
                  }
                : null,
          ),
        ],
      ),
      body: Padding(padding: const EdgeInsets.all(16), child: content),
    );
  }

  Future<void> _markRead(UserEvent event, UserEventsNotifier notifier) async {
    final container = ProviderScope.containerOf(context, listen: false);
    await notifier.markRead(event);
    container.invalidate(unreadEventsProvider);
  }

  /// Everything that the filter shows, loaded or not. A friend request and an
  /// invitation into a team stay until they are answered.
  Future<MarkAllReadResult> _markAllRead(UserEventsNotifier notifier) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final showsPeople = ref.read(userEventsProvider).filter.showsPeople;
    final userId = ref.read(currentUserIdProvider);
    final chat = ref.read(chatRepositoryProvider);
    final teamChat = ref.read(teamChatRepositoryProvider);
    final unreadInTeam = ref.read(unreadTeamMessagesProvider).valueOrNull ?? 0;
    final senders =
        ref.read(unreadMessageCountsProvider).valueOrNull?.keys ?? const [];
    final (result, _) = await (
      notifier.markAllRead(
        others: ref.read(unreadEventsProvider).valueOrNull ?? const [],
      ),
      Future.wait([
        if (showsPeople && userId != null)
          for (final sender in senders)
            chat.markConversationAsRead(
              currentUserId: userId,
              friendId: sender,
            ),
        if (showsPeople && teamChat != null && unreadInTeam > 0)
          teamChat.markRead(TeamChatRepository.allMessages),
      ]),
    ).wait;
    container
      ..invalidate(unreadEventsProvider)
      ..invalidate(unreadMessageCountsProvider)
      ..invalidate(unreadTeamMessagesProvider);
    return result;
  }

  /// The friend requests and invitations that wait for an answer, one row for the unread
  /// messages of the team, and one for each conversation in which the user got
  /// a message.
  List<_InboxRow> _people(AppLocalizations loc) {
    final requests = ref.watch(incomingFriendRequestsProvider).valueOrNull;
    final unread =
        ref.watch(unreadMessageCountsProvider).valueOrNull ?? const {};
    final latest = ref.watch(latestReceivedProvider).valueOrNull ?? const {};
    final inTeam = ref.watch(unreadTeamMessagesProvider).valueOrNull ?? 0;
    final invitations = ref.watch(teamInvitationsProvider).valueOrNull;
    final rows = [
      for (final invitation in invitations ?? const <TeamInvitation>[])
        _InboxRow(
          picture: EventPicture.person(invitation.inviter),
          time: invitation.createdAt,
          isUnread: true,
          title: loc.teams_invitation(
            invitation.inviter.nickname,
            invitation.teamName,
          ),
          body: loc.teams_landing_size(
            invitation.memberCount,
            invitation.maxMembers,
          ),
          onTap: () => context.pushNamed(
            'userProfile',
            pathParameters: {'userId': invitation.inviter.id},
          ),
          actions: TeamInvitationAnswer(
            invitation,
            key: ValueKey(invitation.id),
          ),
        ),
      if (inTeam > 0)
        _InboxRow(
          picture: const EventPicture.person(null),
          time: null,
          isUnread: true,
          title: loc.notice_team_message,
          body: loc.friends_unread(inTeam),
          onTap: () => context.pushNamed('teamChat'),
        ),
      for (final request in receivedRequests(requests ?? const []))
        _InboxRow(
          picture: EventPicture.person(request.profile),
          time: request.createdAt,
          isUnread: true,
          title: loc.notice_friend_request(request.profile.nickname),
          body: loc.friends_answer_request,
          onTap: () => context.pushNamed('friends'),
        ),
    ];
    for (final sender in {...unread.keys, ...latest.keys}) {
      final count = unread[sender] ?? 0;
      final profile = ref.watch(publicProfileProvider(sender)).valueOrNull;
      final nickname = profile?.nickname;
      // Nobody can be written to without a visible profile.
      if (nickname == null && count == 0) continue;
      rows.add(
        _InboxRow(
          picture: EventPicture.person(profile),
          time: latest[sender],
          isUnread: count > 0,
          title: nickname == null
              ? loc.chat_title
              : loc.notice_message(nickname),
          body: count > 0 ? loc.friends_unread(count) : loc.friends_open_chat,
          onTap: () =>
              context.pushNamed('chat', pathParameters: {'friendId': sender}),
        ),
      );
    }
    return rows;
  }

  /// The newest first. What has no time yet has just arrived.
  List<_InboxRow> _rows(
    UserEventsState state,
    List<_InboxRow> people,
    AppLocalizations loc,
    UserEventsNotifier notifier,
  ) {
    // Older ones have their place among events that are not loaded yet.
    final end = state.hasMore ? state.items.lastOrNull?.createdAt : null;
    final rows = [
      for (final event in state.filteredItems)
        _InboxRow(
          picture: EventPicture(event),
          time: event.createdAt,
          isUnread: event.isUnread,
          title: _mapTitle(event, loc),
          body: _mapBody(event, loc),
          onTap: _onTap(event, notifier),
        ),
      for (final row in people)
        if (row.isUnread || end == null || !row.time!.isBefore(end)) row,
    ];
    rows.sort(
      (a, b) => switch ((a.time, b.time)) {
        (final a?, final b?) => b.compareTo(a),
        (null, null) => 0,
        (null, _) => -1,
        (_, null) => 1,
      },
    );
    return rows;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _isAppResumed = true;
      _startPollingTimer();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _isAppResumed = false;
      _stopPollingTimer();
    }
  }

  void _startPollingTimer() {
    if (!_isAppResumed) {
      return;
    }
    if (_pollingTimer != null) {
      return;
    }
    _pollingTimer = Timer.periodic(_pollingInterval, (_) => _pollRefresh());
  }

  void _stopPollingTimer() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  void _pollRefresh() {
    if (!mounted) {
      return;
    }
    if (!_isRouteVisibleForPolling()) {
      return;
    }
    final state = ref.read(userEventsProvider);
    if (state.isNotConfigured ||
        state.isLoading ||
        state.isLoadingMore ||
        state.isMarkingAllRead) {
      return;
    }
    ref.read(userEventsProvider.notifier).refresh();
  }

  bool _isRouteVisibleForPolling() {
    if (!mounted) {
      return false;
    }
    if (!TickerMode.valuesOf(context).enabled) {
      return false;
    }
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return false;
    }
    return true;
  }

  Widget _buildErrorState(String message, TextStyle? bodyStyle) {
    return Center(
      child: Text(message, textAlign: TextAlign.center, style: bodyStyle),
    );
  }

  Widget _buildList(
    BuildContext context,
    UserEventsState state,
    List<_InboxRow> rows,
    AppLocalizations loc,
    UserEventsNotifier notifier,
    bool isMarkingAllRead,
  ) {
    final listPhysics = isMarkingAllRead
        ? const NeverScrollableScrollPhysics()
        : const AlwaysScrollableScrollPhysics();
    final theme = Theme.of(context);
    final skin = AppSkin.of(context);
    final hasItems = rows.isNotEmpty;
    final loadingExtras = hasItems && state.isLoadingMore ? 1 : 0;
    final itemCount = hasItems ? rows.length + loadingExtras : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFilterBar(loc, state.filter, notifier.setFilter),
        const SizedBox(height: 12),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              if (isMarkingAllRead) {
                return;
              }
              await notifier.refresh();
            },
            child: ListView.separated(
              controller: _scrollController,
              physics: listPhysics,
              itemCount: itemCount,
              separatorBuilder: (context, index) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                if (!hasItems) {
                  return MessageView(
                    scene: MessageScene.quiet,
                    text: loc.eventsEmptyTitle,
                  );
                }

                if (index >= rows.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final row = rows[index];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: skin.cardRadius),
                  tileColor: row.isUnread
                      ? skin.palette.tint
                      : skin.palette.card,
                  leading: row.picture,
                  trailing: row.isUnread ? _unreadDot(skin) : null,
                  title: Text(
                    row.title,
                    style: row.isUnread
                        ? theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          )
                        : null,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.body),
                      if (row.time case final time?) ...[
                        const SizedBox(height: 4),
                        Text(
                          loc.dateTime(time),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      if (row.actions case final actions?) ...[
                        const SizedBox(height: 8),
                        actions,
                      ],
                    ],
                  ),
                  onTap: row.onTap,
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterBar(
    AppLocalizations loc,
    EventsFilter selected,
    void Function(EventsFilter) onFilterChanged,
  ) {
    final segments = EventsFilter.values
        .map(
          (filter) => ButtonSegment<EventsFilter>(
            value: filter,
            label: Text(_filterLabel(filter, loc)),
          ),
        )
        .toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SegmentedButton<EventsFilter>(
        segments: segments,
        selected: <EventsFilter>{selected},
        onSelectionChanged: (selection) {
          if (selection.isEmpty) return;
          onFilterChanged(selection.first);
        },
      ),
    );
  }

  Widget _unreadDot(AppSkin skin) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(
      color: skin.palette.primary,
      shape: BoxShape.circle,
    ),
  );

  VoidCallback? _onTap(UserEvent event, UserEventsNotifier notifier) {
    final (route, parameters) = switch (event) {
      UserEvent(:final ticketId?) => ('ticket', {'ticketId': ticketId}),
      UserEvent(:final challengeId?) => (
        'challenge',
        {'challengeId': challengeId},
      ),
      UserEvent(:final penaltyId?) => ('penaltyDuel', {'duelId': penaltyId}),
      UserEvent(:final footballQuizId?) => (
        'footballQuizGame',
        {'gameId': footballQuizId},
      ),
      UserEvent(:final moreLessId?) => ('moreLessGame', {'gameId': moreLessId}),
      UserEvent(:final cardBattleId?) => (
        'cardBattleGame',
        {'battleId': cardBattleId},
      ),
      UserEvent(:final cupId?) => ('cup', {'cupId': cupId}),
      UserEvent(isTeam: true) => ('team', const <String, String>{}),
      UserEvent(machineGameId: final gameId?) => (
        'machineGame',
        {'gameId': gameId},
      ),
      UserEvent(isMachine: true) => ('machine', const <String, String>{}),
      UserEvent(:final newPlayerId?) => ('adminUser', {'userId': newPlayerId}),
      UserEvent(type: 'tip_reactions') => (
        'matchFeed',
        const <String, String>{},
      ),
      _ => (null, const <String, String>{}),
    };
    if (route == null) {
      return event.isUnread ? () => _markRead(event, notifier) : null;
    }
    return () {
      if (event.isUnread) _markRead(event, notifier);
      context.pushNamed(route, pathParameters: parameters);
    };
  }

  bool _isAdjustment(UserEvent event) =>
      (event.type == 'tippcoin_credit' || event.type == 'tippcoin_debit') &&
      event.code == 'adjustment';

  String _mapTitle(UserEvent event, AppLocalizations loc) {
    if (_isAdjustment(event)) {
      return loc.event_adjustment_title;
    }
    if (event.isTicketSettled) {
      switch (event.code) {
        case 'won':
          return loc.event_ticket_won_title;
        case 'lost':
          return loc.event_ticket_lost_title;
        case 'refunded':
          return loc.event_ticket_refunded_title;
      }
    }
    if (event.type == 'challenge') {
      return loc.event_challenge_title;
    }
    if (event.isMachine) return loc.machine_title;
    if (event.penaltyId != null) return loc.penalty_title;
    if (event.footballQuizId != null) return loc.football_quiz_title;
    if (event.moreLessId != null) return loc.more_less_title;
    if (event.cardBattleId != null) return loc.card_battle_title;
    if (event.type == 'cup') {
      return event.payload?['cup_name']?.toString() ?? loc.cups_one;
    }
    if (event.isTeam) {
      return event.payload?['team_name']?.toString() ?? loc.teams_title;
    }
    if (event.type == 'tip_reactions') {
      return loc.event_reactions_title;
    }
    if (event.type == 'new_player') return loc.event_new_player_title;
    if (event.type == 'medal') return loc.event_medal_title;
    if (event.type == 'level_up') return loc.event_level_up_title;
    if (event.badge != null) return loc.event_badge_title;
    if (event.taskTitle(loc.localeName) != null) {
      return loc.event_task_completed_title;
    }
    if (event.type == 'tippcoin_credit') {
      if (event.code == 'signup_bonus') {
        return loc.eventSignupBonusTitle;
      }
      if (event.code == 'daily_bonus') {
        return loc.event_daily_bonus_title;
      }
    }
    return _fallbackText(event);
  }

  String _mapBody(UserEvent event, AppLocalizations loc) {
    if (_isAdjustment(event)) {
      final sign = event.type == 'tippcoin_debit' ? '−' : '+';
      final reason = event.payload?['reason']?.toString() ?? '';
      return loc.event_adjustment_body('$sign${event.amount ?? 0}', reason);
    }
    if (event.isTicketSettled) {
      switch (event.code) {
        case 'won':
          return loc.event_ticket_won_body('${event.amount ?? 0}');
        case 'lost':
          return loc.event_ticket_lost_body;
        case 'refunded':
          return loc.event_ticket_refunded_body('${event.amount ?? 0}');
      }
    }
    if (event.type == 'challenge') {
      return loc.event_challenge_body(event.code ?? '', '${event.amount ?? 0}');
    }
    if (event.penaltyId != null) {
      return loc.event_penalty_body(event.code ?? '');
    }
    if (event.footballQuizId != null) {
      return loc.event_football_quiz_body(event.code ?? '');
    }
    if (event.moreLessId != null) {
      return loc.event_more_less_body(event.code ?? '');
    }
    if (event.cardBattleId != null) {
      return loc.event_card_battle_body(event.code ?? '');
    }
    if (event.isMachine) {
      // Not every win against the machine is worth XP.
      if (event.code == 'won' && event.amount == null) {
        return loc.challenges_status_won;
      }
      return loc.event_machine_body(event.code ?? '', '${event.amount ?? 0}');
    }
    if (event.type == 'cup') {
      return loc.event_cup_body(event.code ?? '', '${event.amount ?? 0}');
    }
    if (event.isTeam) {
      return loc.teamEvent(event);
    }
    if (event.type == 'tip_reactions') {
      return loc.event_reactions_body(event.amount ?? 0);
    }
    if (event.newPlayerName case final nickname?) {
      return loc.event_new_player_body(nickname);
    }
    if (event.type == 'level_up') {
      return loc.event_level_up_body(event.amount ?? 0);
    }
    if (event.type == 'medal') {
      final place = event.amount ?? 0;
      return event.code == 'month'
          ? loc.medals_month(place)
          : loc.medals_week(place);
    }
    if (event.badge case final badge?) {
      return loc.event_badge_body(loc.badgeName(badge), event.amount ?? 0);
    }
    final taskTitle = event.taskTitle(loc.localeName);
    if (taskTitle != null) {
      return loc.event_task_completed_body(taskTitle, '${event.amount ?? 0}');
    }
    if (event.type == 'tippcoin_credit') {
      if (event.code == 'signup_bonus') {
        return loc.eventSignupBonusBody(event.amount?.toString() ?? '0');
      }
      if (event.code == 'daily_bonus') {
        return loc.event_daily_bonus_body(event.amount?.toString() ?? '0');
      }
    }
    return _fallbackText(event);
  }

  String _fallbackText(UserEvent event) {
    final code = event.code;
    final codeSegment = (code != null && code.isNotEmpty) ? ':$code' : '';
    return '${event.type}$codeSegment';
  }

  String _filterLabel(EventsFilter filter, AppLocalizations loc) {
    switch (filter) {
      case EventsFilter.all:
        return loc.eventsFilterAll;
      case EventsFilter.credits:
        return loc.eventsFilterCredits;
      case EventsFilter.tickets:
        return loc.eventsFilterTickets;
      case EventsFilter.social:
        return loc.eventsFilterSocial;
      case EventsFilter.system:
        return loc.eventsFilterSystem;
    }
  }
}

/// An event, a conversation, a friend request or an invitation into a team.
class _InboxRow {
  const _InboxRow({
    required this.picture,
    required this.time,
    required this.isUnread,
    required this.title,
    required this.body,
    required this.onTap,
    this.actions,
  });

  final Widget picture;
  final DateTime? time;
  final bool isUnread;
  final String title;
  final String body;
  final VoidCallback? onTap;

  /// Buttons under the text.
  final Widget? actions;
}
