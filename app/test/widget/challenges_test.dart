import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/challenges/presentation/screens/challenge_screen.dart';
import 'package:tipsterino/src/features/challenges/presentation/screens/new_challenge_screen.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/daily_question/domain/daily_question.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/events/domain/user_event.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/match_questions/presentation/state/match_questions_providers.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';

import '../support/fake_challenges_repository.dart';
import '../support/fake_match_questions_repository.dart';
import '../support/fake_tickets_repository.dart';
import '../support/test_event.dart';

final _now = DateTime.utc(2030, 1, 10, 12);
const _friend = FriendProfile(id: 'zsofi', nickname: 'Zsófi');

Match _match(int id, {Duration closesIn = const Duration(hours: 5)}) => Match(
  id: id,
  leagueId: 1,
  leagueName: 'NB I',
  leagueSortOrder: 1,
  kickoffAt: _now.add(closesIn),
  bettingClosesAt: _now.add(closesIn),
  homeTeam: 'Home $id',
  awayTeam: 'Away $id',
  odds: MatchOdds(
    home: id + 0.1,
    draw: id + 0.2,
    away: id + 0.3,
    updatedAt: _now,
    expiresAt: _now.add(const Duration(days: 1)),
  ),
);

void main() {
  final loc = AppLocalizationsEn();
  late FakeChallengesRepository repository;
  late FakeMatchQuestionsRepository answers;
  late List<Friendship> friends;
  late List<UserEvent> events;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = FakeChallengesRepository();
    answers = FakeMatchQuestionsRepository();
    events = [];
    friends = [
      Friendship(
        userId: 'me',
        friendId: _friend.id,
        status: FriendStatus.accepted,
        createdAt: _now,
        profile: _friend,
        isRequester: true,
      ),
    ];
  });

  Future<void> open(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1800, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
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
          currentUserIdProvider.overrideWithValue('me'),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appSettingsProvider.overrideWith(
            (_) async => const AppSettings({
              'challenge_min_matches': 2,
              'challenge_max_matches': 3,
              'challenge_win_xp': 30,
              'slip_challenge_enabled': 1,
            }),
          ),
          clockProvider.overrideWith((_) => Stream.value(_now)),
          challengesRepositoryProvider.overrideWithValue(repository),
          matchQuestionsRepositoryProvider.overrideWithValue(answers),
          unreadEventsProvider.overrideWith((_) => Stream.value(events)),
          acceptedFriendsProvider.overrideWith((_) => Stream.value(friends)),
          publicProfileProvider.overrideWith((_, _) async => _friend),
          upcomingMatchesProvider.overrideWith(
            (_) async => [
              for (var id = 1; id <= 4; id++) _match(id),
              _match(5, closesIn: Duration.zero),
            ],
          ),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  bool isEnabled(WidgetTester tester, String label) => tester
      .widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text(label),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      )
      .enabled;

  testWidgets('the tips of the slip go into a new challenge', (tester) async {
    await open(tester, '/matches/slip');
    final slip = ProviderScope.containerOf(
      tester.element(find.byType(TipsterinoApp)),
    ).read(betSlipProvider.notifier);
    await slip.toggle(testPick(1));
    await tester.pumpAndSettle();
    // Available even below the minimum, so the user can add more matches.
    expect(find.text(loc.bet_slip_challenge), findsOneWidget);

    await slip.toggle(testPick(2, outcome: BetOutcome.away));
    await tester.pumpAndSettle();
    await tap(tester, loc.bet_slip_challenge);
    await tap(tester, _friend.nickname);
    expect(find.text(loc.challenges_chosen(2)), findsOneWidget);
    repository.answer = const ChallengeRefused('too_many_challenges', limit: 5);
    await tap(tester, loc.challenges_send);
    expect(repository.sent.single.tips, {
      1: BetOutcome.home,
      2: BetOutcome.away,
    });
  });

  testWidgets('a friend is challenged on the chosen matches', (tester) async {
    await open(tester, '/challenges');
    expect(find.text(loc.challenges_empty_open), findsOneWidget);
    await tap(tester, loc.challenges_new);
    await tap(tester, 'Zsófi');

    expect(find.text(loc.challenges_choose(2, 3, 'Zsófi')), findsOneWidget);
    expect(find.text('Home 5'), findsNothing, reason: 'it is closed');
    await tap(tester, '1.10');
    expect(isEnabled(tester, loc.challenges_send), isFalse);
    await tap(tester, '2.20');
    await tap(tester, '3.30');
    await tap(tester, '4.10');
    expect(find.text(loc.challenges_max(3)), findsOneWidget);
    await tap(tester, '3.30');
    expect(find.text(loc.challenges_chosen(2)), findsOneWidget);

    // A lost answer: the next try repeats the same request.
    repository.answer = Exception('offline');
    await tap(tester, loc.challenges_send);
    expect(find.text(loc.challenges_error_generic), findsOneWidget);
    final created = testChallenge('created', isChallenger: true);
    repository
      ..open = [created]
      ..answer = ChallengeSaved(created);
    await tap(tester, loc.challenges_send);

    expect(repository.requestIds.toSet(), hasLength(1));
    expect(repository.sent.last.id, 'zsofi');
    expect(repository.sent.last.tips, {1: BetOutcome.home, 2: BetOutcome.draw});
    expect(find.byType(ChallengeScreen), findsOneWidget);
    expect(find.text(loc.challenges_status_invited('Zsófi')), findsOneWidget);
    expect(find.text(loc.challenges_decline), findsNothing);
  });

  group('something new on a closed challenge', () {
    int selectedTab(WidgetTester tester) =>
        tester.widget<TabBar>(find.byType(TabBar)).controller!.index;

    Finder badgeOn(String label) => find.descendant(
      of: find.ancestor(of: find.text(label), matching: find.byType(Tab)),
      matching: find.byType(Badge),
    );

    setUp(() {
      repository.closed = [testChallenge('old', status: 'finished')];
      events = [
        testEvent('e1', type: 'challenge', payload: {'challenge_id': 'old'}),
      ];
    });

    testWidgets('opens the closed ones when none is open', (tester) async {
      await open(tester, '/challenges');
      expect(selectedTab(tester), 1);
      expect(badgeOn(loc.challenges_closed), findsOneWidget);
      expect(badgeOn(loc.challenges_open), findsNothing);

      await tap(tester, loc.challenges_open);
      expect(selectedTab(tester), 0);
      expect(find.text(loc.challenges_empty_open), findsOneWidget);
    });

    testWidgets('is only marked when there is an open one', (tester) async {
      repository.open = [testChallenge('current')];
      await open(tester, '/challenges');
      expect(selectedTab(tester), 0);
      expect(badgeOn(loc.challenges_closed), findsOneWidget);
    });

    testWidgets('without news the open ones come first', (tester) async {
      events = [];
      await open(tester, '/challenges');
      expect(selectedTab(tester), 0);
      expect(badgeOn(loc.challenges_closed), findsNothing);
    });
  });

  testWidgets('the server can refuse a challenge', (tester) async {
    await open(tester, '/challenges/new/zsofi');
    await tap(tester, '1.10');
    await tap(tester, '2.20');
    repository.answer = const ChallengeRefused('too_many_challenges', limit: 5);
    await tap(tester, loc.challenges_send);
    expect(find.text(loc.challenges_error_limit(5)), findsOneWidget);
  });

  testWidgets('without friends the friend search is offered', (tester) async {
    friends = [];
    await open(tester, '/challenges/new');
    expect(find.text(loc.challenges_find_friends), findsOneWidget);
  });

  testWidgets('an invitation is accepted with a tip on every match', (
    tester,
  ) async {
    repository.open = [testChallenge('c')];
    await open(tester, '/home');
    await tap(tester, loc.challenges_status_invited_me('Zsófi'));

    expect(isEnabled(tester, loc.challenges_accept), isFalse);
    await tester.tap(find.text('2.10').first);
    await tester.tap(find.text('3.40').last);
    await tester.pumpAndSettle();
    final accepted = testChallenge(
      'c',
      status: 'accepted',
      matches: [
        testChallengeMatch(1, mine: 'home'),
        testChallengeMatch(2, mine: 'away'),
      ],
    );
    repository
      ..answer = ChallengeSaved(accepted)
      ..open = [accepted];
    await tap(tester, loc.challenges_accept);

    expect(repository.sent.single.tips, {
      1: BetOutcome.home,
      2: BetOutcome.away,
    });
    expect(find.text(loc.challenges_status_ready), findsOneWidget);

    // Still open: a tip can be changed.
    expect(isEnabled(tester, loc.challenges_save), isFalse);
    await tester.tap(find.text('3.30').first);
    await tester.pumpAndSettle();
    await tap(tester, loc.challenges_save);
    expect(repository.sent.last.tips, {1: BetOutcome.draw, 2: BetOutcome.away});
  });

  testWidgets('an invitation is declined after a question', (tester) async {
    repository.open = [testChallenge('c')];
    await open(tester, '/challenges/c');
    await tap(tester, loc.challenges_decline);
    await tester.tap(find.text(loc.challenges_decline).last);
    await tester.pumpAndSettle();
    expect(find.text(loc.challenges_status_declined), findsOneWidget);
    expect(find.text(loc.challenges_accept), findsNothing);
  });

  testWidgets('a finished challenge shows points, tips and the record', (
    tester,
  ) async {
    repository.closed = [
      testChallenge(
        'c',
        status: 'finished',
        result: 'won',
        myPoints: 2.1,
        matches: [
          testChallengeMatch(1, result: 'home', mine: 'home', theirs: 'draw'),
          testChallengeMatch(2, result: 'void', mine: 'home', theirs: 'home'),
        ],
      ),
    ];
    await open(tester, '/challenges');
    await tap(tester, loc.challenges_closed);
    await tap(tester, loc.challenges_result_won('Zsófi'));

    expect(find.text('2.10 – 0.00'), findsOneWidget);
    expect(find.text(loc.challenges_record(2, 0, 1)), findsOneWidget);
    expect(
      find.text(loc.challenges_points(loc.bet_outcome_home, '2.10')),
      findsOneWidget,
    );
    expect(
      find.text(loc.challenges_points(loc.bet_outcome_draw, '0.00')),
      findsOneWidget,
    );
    expect(find.text('2–1'), findsOneWidget);
    expect(find.text(loc.tip_status_void), findsOneWidget);

    await tap(tester, loc.challenges_rematch);
    expect(find.byType(NewChallengeScreen), findsOneWidget);
  });

  testWidgets('without a challenge left for today both steps say so', (
    tester,
  ) async {
    await open(tester, '/challenges/new');
    expect(find.text(loc.challenges_left(2)), findsOneWidget);

    repository.left = 0;
    await tester.pumpWidget(const SizedBox());
    await open(tester, '/challenges/new');
    expect(find.text(loc.challenges_used), findsOneWidget);
    await open(tester, '/challenges/new/zsofi');
    expect(find.text(loc.challenges_used), findsOneWidget);
    expect(find.text(loc.challenges_send), findsNothing);
  });

  testWidgets('a friend who declined enough today cannot be chosen', (
    tester,
  ) async {
    repository.declinedToday = {_friend.id};
    await open(tester, '/challenges/new');
    expect(find.text(loc.challenges_friend_declined), findsOneWidget);
    await tap(tester, _friend.nickname);
    expect(find.byType(NewChallengeScreen), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await open(tester, '/challenges/new/zsofi');
    expect(find.text(loc.challenges_error_declined_today), findsOneWidget);
    expect(find.text(loc.challenges_send), findsNothing);
  });

  testWidgets('no rematch with someone who is not a friend any more', (
    tester,
  ) async {
    friends = [];
    repository.closed = [testChallenge('c', status: 'finished', result: 'won')];
    await open(tester, '/challenges/c');
    expect(find.text(loc.challenges_result_won('Zsófi')), findsOneWidget);
    expect(find.text(loc.challenges_rematch), findsNothing);
  });

  testWidgets('the tip of the friend is hidden until the kickoff', (
    tester,
  ) async {
    repository.open = [
      Challenge.fromMap({
        'id': 'c',
        'status': 'accepted',
        'is_challenger': true,
        'closes_at': '2030-01-10T11:00:00+00:00',
        'opponent': {'id': 'zsofi', 'nickname': 'Zsófi', 'avatar_key': null},
        'result': null,
        'my_points': 0,
        'their_points': 0,
        'record': {'won': 0, 'lost': 0, 'draw': 0},
        'matches': [testChallengeMatch(1, mine: 'home')],
      }),
    ];
    await open(tester, '/challenges/c');
    expect(find.text(loc.challenges_status_running), findsOneWidget);
    expect(find.text(loc.challenges_hidden), findsOneWidget);
    expect(find.byType(OutcomeButtons), findsNothing);
  });

  testWidgets('questions are answered one by one, next to the tips', (
    tester,
  ) async {
    Challenge withAnswer(String? mine) => testChallenge(
      'c1',
      questions: [
        testMatchQuestion(1, mine: mine),
        testMatchQuestion(
          2,
          kind: 'more_corners',
          options: ['home', 'draw', 'away'],
          fixtureId: 2,
        ),
        testMatchQuestion(3, kind: 'of_a_newer_version'),
      ],
    );
    repository.open = [withAnswer(null)];
    await open(tester, '/challenges/c1');
    expect(find.text(loc.match_questions_title), findsOneWidget);
    expect(find.text(loc.question_both_score), findsOneWidget);
    expect(find.text(loc.question_more_corners), findsOneWidget);
    expect(find.text(loc.match_questions_points('1.00')), findsNWidgets(2));

    await tester.tap(find.text('2.10').first);
    await tester.pumpAndSettle();
    answers.onSaved = () => repository.open = [withAnswer('yes')];
    await tap(tester, loc.question_yes);
    expect(answers.sent.last, (1, QuestionAnswer.yes));
    expect(isEnabled(tester, loc.question_yes), isFalse);
    expect(isEnabled(tester, loc.question_no), isTrue);
    expect(
      find.text(loc.challenges_accept),
      findsOneWidget,
      reason: 'the tips are still to be sent',
    );

    answers.isSaved = false;
    await tap(tester, loc.question_no);
    expect(find.text(loc.question_closed), findsOneWidget);
    expect(isEnabled(tester, loc.question_yes), isFalse, reason: 'it stays');

    answers.fails = true;
    await tap(tester, loc.question_no);
    expect(find.text(loc.question_send_error), findsOneWidget);
    expect(isEnabled(tester, loc.question_yes), isFalse, reason: 'it stays');
  });

  testWidgets('both answers and the points are shown after the match', (
    tester,
  ) async {
    repository.closed = [
      testChallenge(
        'c1',
        status: 'settled',
        result: 'won',
        matches: [
          testChallengeMatch(1, kickoffAt: '2030-01-10T10:00:00+00:00'),
          testChallengeMatch(2),
        ],
        questions: [
          testMatchQuestion(
            1,
            status: 'settled',
            correct: 'yes',
            mine: 'yes',
            theirs: 'no',
          ),
          testMatchQuestion(2, status: 'void', fixtureId: 2),
        ],
      ),
    ];
    await open(tester, '/challenges/c1');
    expect(find.text(loc.match_questions_hint), findsNothing);
    expect(find.text(loc.match_questions_right('1.00')), findsOneWidget);
    expect(find.text(loc.question_void), findsOneWidget);
    expect(
      find.text(loc.question_no),
      findsNWidgets(3),
      reason: 'two buttons and the answer of the friend',
    );
    await tester.tap(find.text(loc.question_no).first, warnIfMissed: false);
    expect(answers.sent, isEmpty);
  });

  testWidgets('a failed list can be loaded again, a lost challenge is told', (
    tester,
  ) async {
    repository.fails = true;
    await open(tester, '/challenges');
    expect(find.text(loc.challenges_load_error), findsOneWidget);
    repository.fails = false;
    await tap(tester, loc.common_retry);
    expect(find.text(loc.challenges_empty_open), findsOneWidget);

    await open(tester, '/challenges/unknown');
    expect(find.text(loc.challenges_not_found), findsOneWidget);
  });

  testWidgets('the menu stays while friends, chat and challenges open', (
    tester,
  ) async {
    await open(tester, '/meghivo/code');
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    for (final location in [
      '/friends',
      '/invite-friends',
      '/chat/zsofi',
      '/users/zsofi',
      '/challenges',
      '/challenges/new/zsofi',
      '/challenges/c',
    ]) {
      unawaited(router.push(location));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: location);
      expect(router.state.uri.path, location);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        4,
        reason: location,
      );
    }

    expect(find.byType(BackButton), findsOneWidget);
    await tap(tester, loc.matchesTab);
    expect(router.state.uri.path, '/matches');
  });
}
