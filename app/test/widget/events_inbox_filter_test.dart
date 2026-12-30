import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/events/data/user_events_repository.dart';
import 'package:tipsterino/src/features/events/domain/user_event.dart';
import 'package:tipsterino/src/features/events/presentation/screens/events_inbox_screen.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/event_picture.dart';
import 'package:tipsterino/src/shared/widgets/robot_picture.dart';

class FakeUserEventsRepository implements UserEventsRepository {
  @override
  Stream<List<UserEvent>> watchUnread(String userId) => const Stream.empty();

  FakeUserEventsRepository(this._events);

  final List<UserEvent> _events;
  final List<String> readIds = [];

  @override
  Future<List<UserEvent>> fetchPage({
    required int offset,
    required int limit,
  }) async {
    await Future<void>.delayed(Duration.zero);
    return List<UserEvent>.from(_events);
  }

  @override
  Future<void> markRead({required String id}) async {
    readIds.add(id);
    await Future<void>.delayed(Duration.zero);
  }
}

Widget _buildTestScreen(FakeUserEventsRepository repository) {
  return ProviderScope(
    overrides: [
      userEventsRepositoryProvider.overrideWithValue(repository),
      supabaseConfigProvider.overrideWithValue(
        const SupabaseConfiguration(isConfigured: true),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const EventsInboxScreen(),
    ),
  );
}

UserEvent _machineEvent() {
  final now = DateTime.now();
  return UserEvent(
    id: 'machine-1',
    type: 'machine',
    code: '',
    amount: null,
    payload: null,
    createdAt: now,
    readAt: null,
  );
}

UserEvent _signupBonusEvent() {
  final now = DateTime.now();
  return UserEvent(
    id: 'bonus-1',
    type: 'tippcoin_credit',
    code: 'signup_bonus',
    amount: 100,
    payload: null,
    createdAt: now,
    readAt: null,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('filter bar toggles events', (tester) async {
    final repo = FakeUserEventsRepository([
      _signupBonusEvent(),
      _machineEvent(),
    ]);

    await tester.pumpWidget(_buildTestScreen(repo));
    await tester.pumpAndSettle();

    final loc = await AppLocalizations.delegate.load(const Locale('en'));

    expect(find.text(loc.eventSignupBonusTitle), findsOneWidget);
    expect(find.text(loc.machine_title), findsWidgets);

    final creditsFilter = find.text(loc.eventsFilterCredits);
    await tester.tap(creditsFilter);
    await tester.pumpAndSettle();

    expect(find.text(loc.eventSignupBonusTitle), findsOneWidget);
    expect(find.text(loc.machine_title), findsNothing);
  });

  testWidgets('every row has a picture, an empty inbox has the robot', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildTestScreen(
        FakeUserEventsRepository([_signupBonusEvent(), _machineEvent()]),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EventPicture), findsNWidgets(2));
    expect(find.byType(RobotPicture), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_buildTestScreen(FakeUserEventsRepository([])));
    await tester.pumpAndSettle();
    expect(find.byType(EventPicture), findsNothing);
    expect(find.byType(RobotPicture), findsOneWidget);
    expect(find.text('No events yet'), findsOneWidget);
  });

  testWidgets('balance corrections show amount and reason under credits', (
    tester,
  ) async {
    UserEvent correction(String id, String type) => UserEvent(
      id: id,
      type: type,
      code: 'adjustment',
      amount: 35,
      payload: const {'reason': 'Test'},
      createdAt: DateTime.now(),
      readAt: null,
    );

    await tester.pumpWidget(
      _buildTestScreen(
        FakeUserEventsRepository([
          correction('1', 'tippcoin_credit'),
          correction('2', 'tippcoin_debit'),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Credits'));
    await tester.pumpAndSettle();

    expect(find.text('Balance correction'), findsNWidgets(2));
    expect(find.text('+35 TippCoins. Reason: Test'), findsOneWidget);
    expect(find.text('−35 TippCoins. Reason: Test'), findsOneWidget);
  });

  testWidgets('settled tickets have their own filter and open the ticket', (
    tester,
  ) async {
    UserEvent settled(String code, int amount) => UserEvent(
      id: code,
      type: 'ticket_settled',
      code: code,
      amount: amount,
      payload: {'ticket_id': 'ticket-$code'},
      createdAt: DateTime.now(),
      readAt: null,
    );
    final repository = FakeUserEventsRepository([
      _signupBonusEvent(),
      settled('won', 629),
      settled('lost', 0),
      settled('refunded', 100),
    ]);
    final router = GoRouter(
      initialLocation: '/events',
      routes: [
        GoRoute(
          path: '/events',
          builder: (context, state) => const EventsInboxScreen(),
        ),
        GoRoute(
          path: '/bets/:ticketId',
          name: 'ticket',
          builder: (context, state) =>
              Text('opened ${state.pathParameters['ticketId']}'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userEventsRepositoryProvider.overrideWithValue(repository),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: true),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(find.text(loc.eventsFilterTickets));
    await tester.pumpAndSettle();

    expect(find.text(loc.eventSignupBonusTitle), findsNothing);
    expect(find.text(loc.event_ticket_won_title), findsOneWidget);
    expect(find.text(loc.event_ticket_won_body('629')), findsOneWidget);
    expect(find.text(loc.event_ticket_lost_title), findsOneWidget);
    expect(find.text(loc.event_ticket_refunded_body('100')), findsOneWidget);

    await tester.tap(find.text(loc.event_ticket_won_title));
    await tester.pumpAndSettle();
    expect(find.text('opened ticket-won'), findsOneWidget);
    expect(repository.readIds, ['won']);

    // Back leads to the notifications.
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text(loc.event_ticket_lost_title), findsOneWidget);
  });

  testWidgets('a completed task shows its title and XP', (tester) async {
    final repo = FakeUserEventsRepository([
      UserEvent(
        id: 'task-1',
        type: 'task_completed',
        code: 'daily_hit',
        amount: 20,
        payload: const {
          'title_hu': 'Találj el egy meccset',
          'title_en': 'Get a match right',
        },
        createdAt: DateTime.now(),
        readAt: null,
      ),
    ]);
    await tester.pumpWidget(_buildTestScreen(repo));
    await tester.pumpAndSettle();

    expect(find.text('Task completed'), findsOneWidget);
    expect(find.text('Get a match right (+20 XP)'), findsOneWidget);
  });

  testWidgets('a new player opens on the admin page', (tester) async {
    final repo = FakeUserEventsRepository([
      UserEvent(
        id: 'new-player',
        type: 'new_player',
        code: null,
        amount: null,
        payload: const {'user_id': 'p1', 'nickname': 'zsofi'},
        createdAt: DateTime.now(),
        readAt: null,
      ),
    ]);
    final router = GoRouter(
      initialLocation: '/events',
      routes: [
        GoRoute(
          path: '/events',
          builder: (context, state) => const EventsInboxScreen(),
        ),
        GoRoute(
          path: '/admin/users/:userId',
          name: 'adminUser',
          builder: (context, state) =>
              Text('opened ${state.pathParameters['userId']}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userEventsRepositoryProvider.overrideWithValue(repo),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: true),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('New player'), findsOneWidget);
    await tester.tap(find.text('zsofi signed up.'));
    await tester.pumpAndSettle();
    expect(find.text('opened p1'), findsOneWidget);
  });

  testWidgets('a new badge shows its name and XP', (tester) async {
    final repo = FakeUserEventsRepository([
      UserEvent(
        id: 'badge-1',
        type: 'badge_earned',
        code: 'first_hit',
        amount: 20,
        payload: null,
        createdAt: DateTime.now(),
        readAt: null,
      ),
    ]);
    await tester.pumpWidget(_buildTestScreen(repo));
    await tester.pumpAndSettle();

    expect(find.text('New badge'), findsOneWidget);
    expect(find.text('First hit (+20 XP)'), findsOneWidget);
  });

  testWidgets('a round against the machine is readable', (tester) async {
    final repo = FakeUserEventsRepository([
      UserEvent(
        id: 'machine-1',
        type: 'machine',
        code: 'won',
        amount: 30,
        payload: const {'round_id': 'round-1'},
        createdAt: DateTime.now(),
        readAt: null,
      ),
    ]);
    await tester.pumpWidget(_buildTestScreen(repo));
    await tester.pumpAndSettle();

    expect(find.text('Beat the machine'), findsOneWidget);
    expect(find.text('You beat the machine! +30 XP'), findsOneWidget);
  });

  testWidgets('challenge events are readable', (tester) async {
    UserEvent challenge(String code, [int? xp]) => UserEvent(
      id: code,
      type: 'challenge',
      code: code,
      amount: xp,
      payload: const {'challenge_id': 'challenge-1'},
      createdAt: DateTime.now(),
      readAt: null,
    );
    final repo = FakeUserEventsRepository([
      challenge('invited'),
      challenge('won', 30),
    ]);
    await tester.pumpWidget(_buildTestScreen(repo));
    await tester.pumpAndSettle();

    expect(find.text('Challenge'), findsNWidgets(2));
    expect(find.text('A friend challenged you.'), findsOneWidget);
    expect(find.text('You won! +30 XP'), findsOneWidget);

    final router = GoRouter(
      initialLocation: '/events',
      routes: [
        GoRoute(
          path: '/events',
          builder: (context, state) => const EventsInboxScreen(),
        ),
        GoRoute(
          path: '/challenges/:challengeId',
          name: 'challenge',
          builder: (context, state) =>
              Text('opened ${state.pathParameters['challengeId']}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          userEventsRepositoryProvider.overrideWithValue(repo),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: true),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('A friend challenged you.'));
    await tester.pumpAndSettle();
    expect(find.text('opened challenge-1'), findsOneWidget);
  });

  testWidgets('reactions to tips are readable', (tester) async {
    final repo = FakeUserEventsRepository([
      UserEvent(
        id: 'reactions',
        type: 'tip_reactions',
        code: 'received',
        amount: 3,
        payload: const {'day': '2026-12-27'},
        createdAt: DateTime.now(),
        readAt: null,
      ),
    ]);
    await tester.pumpWidget(_buildTestScreen(repo));
    await tester.pumpAndSettle();

    expect(find.text('Reactions to your tips'), findsOneWidget);
    expect(find.text('You got 3 reactions from your friends.'), findsOneWidget);
  });
}
