import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/app/router/app_router.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/chat/data/chat_repository.dart';
import 'package:tipsterino/src/features/chat/providers/chat_providers.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/events/data/user_events_repository.dart';
import 'package:tipsterino/src/features/events/domain/user_event.dart';
import 'package:tipsterino/src/features/friends/data/friends_repository.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/teams/data/team_chat_repository.dart';
import 'package:tipsterino/src/features/teams/domain/team_invitation.dart';
import 'package:tipsterino/src/features/teams/teams.dart';

import '../support/fake_challenges_repository.dart';
import '../support/fake_team_chat_repository.dart';
import '../support/fake_teams_repository.dart';
import '../support/test_event.dart';

class _FakeFriends extends FriendsRepository {
  _FakeFriends() : super(const SupabaseConfiguration(isConfigured: false));

  @override
  Future<FriendProfile?> fetchProfile(String userId) async => userId == 'gone'
      ? null
      : FriendProfile(id: userId, nickname: 'n_$userId');
}

class _FakeEvents implements UserEventsRepository {
  final read = <String>[];

  @override
  Future<void> markRead({required String id}) async => read.add(id);

  @override
  Future<List<UserEvent>> fetchPage({
    required int offset,
    required int limit,
  }) async => offset == 0 ? page : const [];

  /// What the notifications load.
  List<UserEvent> page = [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeChat extends ChatRepository {
  _FakeChat() : super(const SupabaseConfiguration(isConfigured: false));

  Map<String, DateTime> latest = {};
  final read = <String>[];

  @override
  Future<Map<String, DateTime>> fetchLatestReceived(String userId) async =>
      latest;

  @override
  Future<void> markConversationAsRead({
    required String currentUserId,
    required String friendId,
  }) async => read.add(friendId);
}

Friendship _request(String from, {bool isRequester = false}) => Friendship(
  userId: from,
  friendId: 'me',
  status: FriendStatus.pending,
  createdAt: DateTime.utc(2030),
  profile: FriendProfile(id: from, nickname: 'n_$from'),
  isRequester: isRequester,
);

UserEvent _challengeEvent(String challengeId, String code, int minute) =>
    testEvent(
      '$challengeId-$code',
      type: 'challenge',
      code: code,
      payload: {'challenge_id': challengeId},
      createdAt: DateTime.utc(2030, 1, 1, 12, minute),
    );

final _userId = StateProvider<String?>((_) => 'me');

void main() {
  final loc = AppLocalizationsEn();
  late StreamController<Map<String, int>> messages;
  late StreamController<List<Friendship>> requests;
  late StreamController<List<UserEvent>> events;
  late StreamController<int> teamMessages;
  late StreamController<List<TeamInvitation>> teamInvitations;
  late FakeTeamsRepository teams;
  late FakeTeamChatRepository teamChat;
  late _FakeEvents eventsRepository;
  late _FakeChat chat;
  late ProviderContainer container;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    messages = StreamController.broadcast();
    requests = StreamController.broadcast();
    events = StreamController.broadcast();
    teamMessages = StreamController.broadcast();
    teamInvitations = StreamController.broadcast();
    teams = FakeTeamsRepository();
    teamChat = FakeTeamChatRepository();
    eventsRepository = _FakeEvents();
    chat = _FakeChat();
  });

  /// Starts the app with what was already there.
  Future<void> pump(
    WidgetTester tester, {
    Map<String, int> unread = const {},
    List<Friendship> pending = const [],
    List<UserEvent> unreadEvents = const [],
  }) async {
    tester.view
      ..physicalSize = const Size(800, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      // Ends with the widgets, and so do its timers.
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: const AuthViewState(
                status: AuthStatus.authenticated,
              ),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          clockProvider.overrideWith((_) => Stream.value(DateTime.utc(2030))),
          appSettingsProvider.overrideWith(
            (_) async => const AppSettings({'teams_enabled': 1}),
          ),
          currentUserIdProvider.overrideWith((ref) => ref.watch(_userId)),
          chatRepositoryProvider.overrideWithValue(chat),
          friendsRepositoryProvider.overrideWithValue(_FakeFriends()),
          userEventsRepositoryProvider.overrideWithValue(eventsRepository),
          challengesRepositoryProvider.overrideWithValue(
            FakeChallengesRepository()..open = [testChallenge('c1')],
          ),
          unreadMessageCountsProvider.overrideWith((ref) {
            ref.watch(currentUserIdProvider);
            return messages.stream;
          }),
          incomingFriendRequestsProvider.overrideWith((_) => requests.stream),
          unreadEventsProvider.overrideWith((_) => events.stream),
          unreadTeamMessagesProvider.overrideWith((_) => teamMessages.stream),
          teamChatRepositoryProvider.overrideWithValue(teamChat),
          teamsRepositoryProvider.overrideWithValue(teams),
          teamInvitationsProvider.overrideWith((_) => teamInvitations.stream),
        ],
        child: const TipsterinoApp(),
      ),
    );
    container = ProviderScope.containerOf(
      tester.element(find.byType(TipsterinoApp)),
    );
    await tester.pump();
    messages.add(unread);
    requests.add(pending);
    events.add(unreadEvents);
    await tester.pumpAndSettle();
  }

  bool menuHasDot(WidgetTester tester) => tester
      .widgetList<Badge>(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byType(Badge),
        ),
      )
      .any((badge) => badge.isLabelVisible);
  String path() => container.read(goRouterProvider).state.uri.path;
  // The notice goes away by itself, so its timer has to end within the test.
  Future<void> finish(WidgetTester tester) async {
    await tester.pump(NoticeHost.duration);
    await tester.pumpAndSettle();
  }

  testWidgets('what was there at the start is only counted', (tester) async {
    await pump(
      tester,
      unread: {'a': 2, 'b': 1},
      pending: [_request('c'), _request('d', isRequester: true)],
      unreadEvents: [
        _challengeEvent('c1', 'accepted', 2),
        _challengeEvent('c1', 'invited', 1),
        testEvent('x', type: 'machine'),
      ],
    );
    // 2 conversations, 1 received request, 3 events.
    expect(find.byTooltip(loc.home_unread_events(6)), findsOneWidget);
    expect(menuHasDot(tester), isTrue);
    expect(find.text(loc.notice_friend_request('n_c')), findsNothing);
    expect(find.byIcon(Icons.close), findsNothing);

    messages.add({});
    requests.add([]);
    events.add([]);
    await tester.pumpAndSettle();
    expect(find.byTooltip(loc.eventsInboxTitle), findsOneWidget);
    expect(menuHasDot(tester), isFalse);
  });

  testWidgets('a new message shows its sender and opens the chat', (
    tester,
  ) async {
    await pump(tester, unread: {'a': 1});
    messages.add({'a': 1, 'b': 1});
    await tester.pumpAndSettle();
    expect(find.text(loc.notice_message('n_b')), findsOneWidget);
    expect(find.byTooltip(loc.home_unread_events(2)), findsOneWidget);

    await tester.tap(find.text(loc.notice_message('n_b')));
    await tester.pumpAndSettle();
    expect(path(), '/chat/b');
    expect(find.text(loc.notice_message('n_b')), findsNothing);

    // The open chat shows the message itself. Another one is announced.
    messages.add({'a': 1, 'b': 2});
    await tester.pumpAndSettle();
    expect(find.text(loc.notice_message('n_b')), findsNothing);
    messages.add({'c': 1, 'b': 2});
    await tester.pumpAndSettle();
    expect(find.text(loc.notice_message('n_c')), findsOneWidget);
    await finish(tester);
    expect(find.text(loc.notice_message('n_c')), findsNothing);
  });

  testWidgets('a busy conversation is announced once until it is read', (
    tester,
  ) async {
    await pump(tester, unread: {'a': 1});
    messages.add({'a': 2});
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close), findsNothing);

    messages.add({});
    await tester.pumpAndSettle();
    messages.add({'a': 1});
    await tester.pumpAndSettle();
    expect(find.text(loc.notice_message('n_a')), findsOneWidget);
    await finish(tester);
    messages.add({'a': 2});
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close), findsNothing);
    expect(find.byTooltip(loc.home_unread_events(1)), findsOneWidget);
  });

  testWidgets('a busy team chat is announced once until it is read', (
    tester,
  ) async {
    await pump(tester);
    for (final (count, isAnnounced) in [
      (3, false), // There at the start.
      (4, false),
      (0, false),
      (1, true),
      (2, false),
    ]) {
      teamMessages.add(count);
      await tester.pumpAndSettle();
      expect(
        find.text(loc.notice_team_message),
        isAnnounced ? findsOneWidget : findsNothing,
      );
      await finish(tester);
    }
    expect(find.byTooltip(loc.home_unread_events(1)), findsOneWidget);
  });

  testWidgets('a message without a visible sender is announced too', (
    tester,
  ) async {
    await pump(tester);
    messages.add({'gone': 1});
    await tester.pumpAndSettle();
    expect(find.text(loc.friends_unread(1)), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(loc.notice_close));
    await tester.pumpAndSettle();
    expect(find.text(loc.friends_unread(1)), findsNothing);
  });

  testWidgets('a new friend request opens the friends', (tester) async {
    await pump(tester);
    requests.add([_request('d', isRequester: true)]);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close), findsNothing);

    requests.add([_request('c'), _request('d', isRequester: true)]);
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.notice_friend_request('n_c')));
    await tester.pumpAndSettle();
    expect(path(), '/friends');
  });

  testWidgets('news of a challenge opens it, which reads the news', (
    tester,
  ) async {
    final old = _challengeEvent('c2', 'won', 1);
    await pump(tester, unreadEvents: [old]);

    // Other events are not announced.
    events.add([testEvent('x', type: 'ticket_settled'), old]);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close), findsNothing);

    final invited = _challengeEvent('c1', 'invited', 2);
    events.add([invited, old]);
    await tester.pumpAndSettle();
    expect(find.byTooltip(loc.home_unread_events(2)), findsOneWidget);
    await tester.tap(find.text(loc.event_challenge_body('invited', '0')));
    await tester.pumpAndSettle();
    expect(path(), '/challenges/c1');
    expect(eventsRepository.read, [invited.id]);
  });

  testWidgets('an admin is told of a new player', (tester) async {
    await pump(tester);
    final event = testEvent(
      'new-player',
      type: 'new_player',
      payload: {'user_id': 'p1', 'nickname': 'zsofi'},
      createdAt: DateTime.utc(2030, 1, 1, 12),
    );
    eventsRepository.page = [event];
    events.add([event]);
    await tester.pumpAndSettle();
    expect(find.byTooltip(loc.home_unread_events(1)), findsOneWidget);
    await tester.tap(find.text(loc.event_new_player_body('zsofi')));
    await tester.pumpAndSettle();
    expect(path(), '/events');
  });

  testWidgets('news of the team opens it, which reads the news', (
    tester,
  ) async {
    await pump(tester);
    final started = testEvent(
      'team-round',
      type: 'team',
      code: 'round',
      payload: {'team_id': 't', 'team_name': 'Keddi Kispad'},
      createdAt: DateTime.utc(2030, 1, 1, 12),
    );
    events.add([started]);
    await tester.pumpAndSettle();
    expect(menuHasDot(tester), isTrue);
    expect(find.byTooltip(loc.home_unread_events(1)), findsOneWidget);
    await tester.tap(find.text(loc.event_team_body('round', '0', '')));
    await tester.pumpAndSettle();
    expect(path(), '/team');
    expect(eventsRepository.read, [started.id]);
  });

  testWidgets('a new invitation into a team opens the page of the team', (
    tester,
  ) async {
    await pump(tester);
    final old = testTeamInvitation('a', 'Old');
    teamInvitations.add([old]);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close), findsNothing);
    expect(menuHasDot(tester), isTrue);
    expect(find.byTooltip(loc.home_unread_events(1)), findsOneWidget);

    teamInvitations.add([testTeamInvitation('b', 'New'), old]);
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.teams_invitation('b', 'New')));
    await tester.pumpAndSettle();
    expect(path(), '/team');
  });

  testWidgets('another user signing in gets no notice of old messages', (
    tester,
  ) async {
    await pump(tester);
    container.read(_userId.notifier).state = 'other';
    await tester.pump();
    messages.add({'a': 4});
    await tester.pumpAndSettle();
    expect(find.byTooltip(loc.home_unread_events(1)), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);
  });

  group('the notifications', () {
    final settled = testEvent(
      'e1',
      type: 'task_completed',
      payload: {'title_en': 'Tip a draw'},
      createdAt: DateTime.utc(2030, 1, 1, 11),
    );

    Future<void> openBell(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pumpAndSettle();
      expect(path(), '/events');
    }

    testWidgets('show the unread messages of the team in one row', (
      tester,
    ) async {
      await pump(tester);
      teamMessages.add(0);
      await tester.pumpAndSettle();
      expect(menuHasDot(tester), isFalse);
      teamMessages.add(2);
      await tester.pumpAndSettle();
      expect(menuHasDot(tester), isTrue);
      expect(find.byTooltip(loc.home_unread_events(1)), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(loc.notice_close));
      await tester.pumpAndSettle();
      await openBell(tester);

      expect(find.text(loc.friends_unread(2)), findsOneWidget);
      await tester.tap(find.byTooltip(loc.eventsMarkAllReadTooltip));
      await tester.pumpAndSettle();
      expect(teamChat.read, [TeamChatRepository.allMessages]);

      await tester.tap(find.text(loc.notice_team_message));
      await tester.pumpAndSettle();
      expect(path(), '/team/chat');
    });

    testWidgets('open a conversation with one tap', (tester) async {
      eventsRepository.page = [settled];
      chat.latest = {
        'a': DateTime.utc(2030, 1, 1, 12),
        'old': DateTime.utc(2030, 1, 1, 10),
      };
      await pump(tester, unread: {'a': 3});
      await openBell(tester);

      // One row for the three messages, the newest first.
      expect(find.text(loc.friends_unread(3)), findsOneWidget);
      final tops = [
        tester.getTopLeft(find.text(loc.notice_message('n_a'))).dy,
        tester.getTopLeft(find.text(loc.event_task_completed_title)).dy,
        tester.getTopLeft(find.text(loc.notice_message('n_old'))).dy,
      ];
      expect(tops, [...tops]..sort());

      await tester.tap(find.text(loc.notice_message('n_a')));
      await tester.pumpAndSettle();
      expect(path(), '/chat/a');
    });

    testWidgets('answer an invitation into a team', (tester) async {
      await pump(tester);
      teamInvitations.add([testTeamInvitation('b', 'New')]);
      await tester.pumpAndSettle();
      await openBell(tester);
      expect(find.text(loc.teams_invitation('b', 'New')), findsOneWidget);
      await tester.tap(find.text(loc.teams_join));
      await tester.pumpAndSettle();
      expect(teams.calls, ['answer to New true']);
      expect(path(), '/team');
    });

    testWidgets('open a friend request', (tester) async {
      await pump(
        tester,
        pending: [_request('c'), _request('d', isRequester: true)],
      );
      await openBell(tester);
      expect(find.text(loc.notice_friend_request('n_d')), findsNothing);
      await tester.tap(find.text(loc.notice_friend_request('n_c')));
      await tester.pumpAndSettle();
      expect(path(), '/friends');
    });

    testWidgets('are all read with one button', (tester) async {
      eventsRepository.page = [settled];
      final notLoaded = _challengeEvent('c1', 'won', 0);
      await pump(
        tester,
        unread: {'a': 3, 'b': 1},
        unreadEvents: [settled, notLoaded],
      );
      await openBell(tester);
      await tester.tap(find.byIcon(Icons.done_all));
      await tester.pumpAndSettle();
      expect(eventsRepository.read.toSet(), {settled.id, notLoaded.id});
      expect(chat.read, ['a', 'b']);
    });

    testWidgets('other filters leave messages alone', (tester) async {
      eventsRepository.page = [settled];
      await pump(tester, unread: {'a': 3}, unreadEvents: [settled]);
      await openBell(tester);
      await tester.tap(find.text(loc.eventsFilterTickets));
      await tester.pumpAndSettle();
      expect(find.text(loc.notice_message('n_a')), findsNothing);
      final button = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.done_all),
          matching: find.byType(IconButton),
        ),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('follow what happens elsewhere', (tester) async {
      eventsRepository.page = [settled];
      await pump(tester, unreadEvents: [settled]);
      await openBell(tester);

      FontWeight? weight(String title) =>
          tester.widget<Text>(find.text(title)).style?.fontWeight;
      expect(weight(loc.event_task_completed_title), FontWeight.w600);

      events.add([_challengeEvent('c1', 'invited', 5)]);
      await tester.pumpAndSettle();
      expect(weight(loc.event_task_completed_title), isNull);
      expect(find.text(loc.event_challenge_title), findsOneWidget);
      await finish(tester);
    });
  });

  testWidgets('opening a ticket reads its result', (tester) async {
    final won = testEvent(
      'e2',
      type: 'ticket_settled',
      code: 'won',
      payload: {'ticket_id': 't1'},
    );
    await pump(tester, unreadEvents: [won]);
    container.read(goRouterProvider).go('/bets/t1');
    await tester.pumpAndSettle();
    expect(eventsRepository.read, ['e2']);
  });

  testWidgets('a live penalty invitation stays longer and opens the duel', (
    tester,
  ) async {
    await pump(tester);
    events.add([
      testEvent(
        'p1-live',
        type: 'penalty',
        code: 'invited_live',
        payload: {'duel_id': 'p1'},
      ),
    ]);
    await tester.pumpAndSettle();
    final text = find.text(loc.event_penalty_body('invited_live'));
    await tester.pump(NoticeHost.duration);
    expect(text, findsOneWidget);
    expect(menuHasDot(tester), isTrue);
    await tester.tap(text);
    await tester.pump();
    // Switched off in this app, so the page itself sends the user home.
    await tester.pumpAndSettle();
    expect(text, findsNothing);
    expect(path(), '/home');
  });

  testWidgets('a notice goes away when its page is opened in another way', (
    tester,
  ) async {
    await pump(tester);
    events.add([_challengeEvent('c1', 'invited', 1)]);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close), findsOneWidget);
    container.read(goRouterProvider).go('/profile');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close), findsOneWidget);
    unawaited(container.read(goRouterProvider).push('/challenges/c1'));
    await tester.pumpAndSettle();
    expect(path(), '/challenges/c1');
    expect(find.byIcon(Icons.close), findsNothing);
  });

  testWidgets('the bell is on every main screen', (tester) async {
    await pump(tester);
    for (final main in ['home', 'matches', 'bets', 'leaderboard', 'profile']) {
      container.read(goRouterProvider).go('/$main');
      await tester.pumpAndSettle();
      expect(
        find.byIcon(Icons.notifications_outlined),
        findsOneWidget,
        reason: main,
      );
    }
  });
}
