import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/app/router/app_router.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/chat/providers/chat_providers.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/events/data/user_events_repository.dart';
import 'package:tipsterino/src/features/events/domain/user_event.dart';
import 'package:tipsterino/src/features/friends/data/friends_repository.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';

import '../support/fake_challenges_repository.dart';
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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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
  late _FakeEvents eventsRepository;
  late ProviderContainer container;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    messages = StreamController.broadcast();
    requests = StreamController.broadcast();
    events = StreamController.broadcast();
    eventsRepository = _FakeEvents();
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
    container = ProviderContainer(
      overrides: [
        authNotifierProvider.overrideWith(
          (ref) => AuthNotifier(
            ref,
            initialState: const AuthViewState(status: AuthStatus.authenticated),
            autoListen: false,
          ),
        ),
        supabaseConfigProvider.overrideWithValue(
          const SupabaseConfiguration(isConfigured: false),
        ),
        clockProvider.overrideWith((_) => Stream.value(DateTime.utc(2030))),
        currentUserIdProvider.overrideWith((ref) => ref.watch(_userId)),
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
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TipsterinoApp(),
      ),
    );
    await tester.pump();
    messages.add(unread);
    requests.add(pending);
    events.add(unreadEvents);
    await tester.pumpAndSettle();
  }

  Finder menuBadge(String count) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(count),
  );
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
        testEvent('x', type: 'task_completed'),
      ],
    );
    // 3 messages, 1 received request, 1 challenge.
    expect(menuBadge('5'), findsOneWidget);
    expect(find.text(loc.notice_friend_request('n_c')), findsNothing);
    expect(find.byIcon(Icons.close), findsNothing);

    messages.add({});
    requests.add([]);
    events.add([]);
    await tester.pumpAndSettle();
    expect(menuBadge('5'), findsNothing);
    expect(menuBadge('0'), findsNothing);
  });

  testWidgets('a new message shows its sender and opens the chat', (
    tester,
  ) async {
    await pump(tester, unread: {'a': 1});
    messages.add({'a': 1, 'b': 1});
    await tester.pumpAndSettle();
    expect(find.text(loc.notice_message('n_b')), findsOneWidget);
    expect(menuBadge('2'), findsOneWidget);

    await tester.tap(find.text(loc.notice_message('n_b')));
    await tester.pumpAndSettle();
    expect(path(), '/chat/b');
    expect(find.text(loc.notice_message('n_b')), findsNothing);

    // The open chat shows the message itself. Another one is announced.
    messages.add({'a': 1, 'b': 2});
    await tester.pumpAndSettle();
    expect(find.text(loc.notice_message('n_b')), findsNothing);
    messages.add({'a': 2, 'b': 2});
    await tester.pumpAndSettle();
    expect(find.text(loc.notice_message('n_a')), findsOneWidget);
    await finish(tester);
    expect(find.text(loc.notice_message('n_a')), findsNothing);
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
    expect(menuBadge('2'), findsOneWidget);
    await tester.tap(find.text(loc.event_challenge_body('invited', '0')));
    await tester.pumpAndSettle();
    expect(path(), '/challenges/c1');
    expect(eventsRepository.read, [invited.id]);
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
    expect(menuBadge('1'), findsOneWidget);
    await tester.tap(find.text(loc.event_team_body('round', '0')));
    await tester.pumpAndSettle();
    expect(path(), '/team');
    expect(eventsRepository.read, [started.id]);
  });

  testWidgets('another user signing in gets no notice of old messages', (
    tester,
  ) async {
    await pump(tester);
    container.read(_userId.notifier).state = 'other';
    await tester.pump();
    messages.add({'a': 4});
    await tester.pumpAndSettle();
    expect(menuBadge('4'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);
  });
}
