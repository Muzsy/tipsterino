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
import 'package:tipsterino/src/features/bets/domain/ticket.dart';
import 'package:tipsterino/src/features/bets/presentation/state/tickets_providers.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/machine/data/machine_repository.dart';
import 'package:tipsterino/src/features/machine/domain/machine_round.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/screens/matches_screen.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';

import '../support/fake_challenges_repository.dart';
import '../support/fake_tickets_repository.dart';

final _now = DateTime.utc(2030, 1, 10, 12);
const _friend = FriendProfile(id: 'zsofi', nickname: 'Zsófi');

Match _match(int id, {Duration closesIn = const Duration(hours: 5)}) => Match(
  id: id,
  leagueId: 1,
  leagueName: 'NB I',
  leagueSortOrder: 1,
  kickoffAt: _now.add(closesIn).add(const Duration(minutes: 2)),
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

TicketTip _tip(
  int id, {
  BetOutcome outcome = BetOutcome.home,
  TipStatus status = TipStatus.open,
  Duration kickoffIn = const Duration(hours: 5),
}) => TicketTip(
  fixtureId: id,
  leagueName: 'NB I',
  homeTeam: 'Home $id',
  awayTeam: 'Away $id',
  kickoffAt: _now.add(kickoffIn),
  outcome: outcome,
  odds: id + 0.1,
  status: status,
);

class _FakeMachineRepository implements MachineRepository {
  final games = <Map<String, dynamic>>[];
  final started = <(String, ChallengeTips)>[];

  @override
  Future<MachineRound?> fetch() async => null;

  @override
  Future<List<MachineRound>> fetchGames() async =>
      games.map(MachineRound.fromMap).toList();

  @override
  Future<bool> submitTips(String roundId, ChallengeTips tips) async => true;

  @override
  Future<MachineGameAnswer> startGame({
    required String requestId,
    required ChallengeTips tips,
  }) async {
    started.add((requestId, tips));
    final game = {
      'round_id': 'g1',
      'closes_at': _now.add(const Duration(hours: 4)).toIso8601String(),
      'closed_at': null,
      'win_xp': 10,
      'my_points': 0,
      'machine_points': 0,
      'has_tipped': true,
      'result': null,
      'started_today': true,
      'record': {'won': 0, 'draw': 0, 'lost': 0},
      'matches': [
        for (final MapEntry(:key, :value) in tips.entries)
          {
            'fixture_id': key,
            'league_name': 'NB I',
            'home_team': 'Home $key',
            'away_team': 'Away $key',
            'kickoff_at': _now.add(const Duration(hours: 5)).toIso8601String(),
            'home_goals': null,
            'away_goals': null,
            'odds_home': key + 0.1,
            'odds_draw': key + 0.2,
            'odds_away': key + 0.3,
            'result': null,
            'my_outcome': value.name,
            'their_outcome': null,
          },
      ],
    };
    games.add(game);
    return MachineGameAnswer.fromMap({'status': 'created', 'game': game});
  }
}

void main() {
  final loc = AppLocalizationsEn();
  late FakeTicketsRepository tickets;
  late FakeChallengesRepository challenges;
  late _FakeMachineRepository machine;
  late List<Friendship> friends;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tickets = FakeTicketsRepository();
    challenges = FakeChallengesRepository();
    machine = _FakeMachineRepository();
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

  Future<ProviderContainer> open(
    WidgetTester tester,
    String location, {
    List<Match>? matches,
    Map<String, int>? extraSettings,
  }) async {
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
            (_) async => AppSettings({
              'stake_min': 10,
              'stake_max': 500,
              'payout_max': 100000,
              'ticket_max_tips': 12,
              'bet_close_minutes': 2,
              'challenge_min_matches': 2,
              'challenge_max_matches': 3,
              'slip_challenge_enabled': 1,
              'machine_enabled': 1,
              'machine_games_enabled': 1,
              'machine_games_per_day': 1,
              'machine_game_win_xp': 10,
              ...?extraSettings,
            }),
          ),
          clockProvider.overrideWith((_) => Stream.value(_now)),
          ticketsRepositoryProvider.overrideWithValue(tickets),
          challengesRepositoryProvider.overrideWithValue(challenges),
          machineRepositoryProvider.overrideWithValue(machine),
          acceptedFriendsProvider.overrideWith((_) => Stream.value(friends)),
          publicProfileProvider.overrideWith((_, _) async => _friend),
          upcomingMatchesProvider.overrideWith(
            (_) async => matches ?? [for (var id = 1; id <= 5; id++) _match(id)],
          ),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(TipsterinoApp)),
    );
  }

  testWidgets('bet slip starts a machine game and trims above max cleanly', (
    tester,
  ) async {
    final container = await open(tester, '/matches/slip');
    final slip = container.read(betSlipProvider.notifier);
    await slip.toggle(testPick(1, outcome: BetOutcome.home));
    await tester.pumpAndSettle();

    // Flexible: available even with 1 pick.
    expect(find.text(loc.bet_slip_challenge), findsOneWidget);
    expect(find.text(loc.bet_slip_machine), findsOneWidget);

    await slip.toggle(testPick(2, outcome: BetOutcome.draw));
    await slip.toggle(testPick(3, outcome: BetOutcome.away));
    await slip.toggle(testPick(4, outcome: BetOutcome.home));
    await tester.pumpAndSettle();

    await tester.tap(find.text(loc.bet_slip_machine));
    await tester.pumpAndSettle();

    // Capped at challenge_max_matches (3) with explanation; slip stays intact.
    expect(find.text(loc.challenges_chosen(3)), findsOneWidget);
    expect(find.text(loc.tip_chooser_prefill_trimmed(3)), findsOneWidget);
    expect(container.read(betSlipProvider).picks, hasLength(4));

    await tester.tap(find.text(loc.machine_start));
    await tester.pumpAndSettle();
    expect(machine.started.single.$2, {
      1: BetOutcome.home,
      2: BetOutcome.draw,
      3: BetOutcome.away,
    });
  });

  testWidgets('open ticket prefills friend challenge and machine game', (
    tester,
  ) async {
    tickets.open = [
      Ticket(
        id: 't-open',
        status: TicketStatus.open,
        stake: 100,
        totalOdds: 8.5,
        potentialPayout: 850,
        createdAt: _now.subtract(const Duration(hours: 1)),
        nextKickoffAt: _now.add(const Duration(hours: 5)),
        tips: [
          _tip(1, outcome: BetOutcome.home),
          _tip(2, outcome: BetOutcome.away),
          // Already started, should not be carried over.
          _tip(
            99,
            outcome: BetOutcome.draw,
            kickoffIn: const Duration(minutes: -10),
          ),
        ],
      ),
    ];

    await open(tester, '/bets/t-open');
    expect(find.text(loc.ticket_reuse_title), findsOneWidget);
    expect(find.text(loc.bet_slip_challenge), findsOneWidget);
    expect(find.text(loc.bet_slip_machine), findsOneWidget);
    expect(find.text(loc.ticket_reuse_to_slip), findsOneWidget);

    // Challenge a friend with the open tips of the submitted ticket.
    await tester.tap(find.text(loc.bet_slip_challenge));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_friend.nickname));
    await tester.pumpAndSettle();
    expect(find.text(loc.challenges_chosen(2)), findsOneWidget);
    challenges.answer = const ChallengeRefused('too_many_challenges', limit: 2);
    await tester.tap(find.text(loc.challenges_send));
    await tester.pumpAndSettle();
    expect(challenges.sent.single.tips, {
      1: BetOutcome.home,
      2: BetOutcome.away,
    });

    // Return to ticket and start a machine game with the same open tips.
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/bets/t-open');
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.bet_slip_machine));
    await tester.pumpAndSettle();
    expect(find.text(loc.challenges_chosen(2)), findsOneWidget);
    await tester.tap(find.text(loc.machine_start));
    await tester.pumpAndSettle();
    expect(machine.started.single.$2, {
      1: BetOutcome.home,
      2: BetOutcome.away,
    });

    // Daily limit now reached: entering from ticket shows the limit message.
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/bets/t-open');
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.bet_slip_machine));
    await tester.pumpAndSettle();
    expect(find.text(loc.machine_games_used), findsOneWidget);
  });

  testWidgets(
    'open ticket merges still-open tips into slip and opens matches screen',
    (tester) async {
      tickets.open = [
        Ticket(
          id: 't-slip',
          status: TicketStatus.open,
          stake: 50,
          totalOdds: 4.0,
          potentialPayout: 200,
          createdAt: _now.subtract(const Duration(minutes: 30)),
          nextKickoffAt: _now.add(const Duration(hours: 5)),
          tips: [
            _tip(1, outcome: BetOutcome.draw),
            _tip(3, outcome: BetOutcome.away),
            _tip(
              99,
              outcome: BetOutcome.home,
              kickoffIn: const Duration(minutes: -5),
            ),
          ],
        ),
      ];

      final container = await open(tester, '/bets/t-slip');
      // Keep an already-selected pick on the slip when reusing a ticket.
      await container
          .read(betSlipProvider.notifier)
          .toggle(testPick(4, outcome: BetOutcome.home));
      await tester.pumpAndSettle();

      await tester.tap(find.text(loc.ticket_reuse_to_slip));
      await tester.pumpAndSettle();

      expect(find.byType(MatchesScreen), findsOneWidget);
      final picks = container.read(betSlipProvider).picks;
      expect(picks.keys, unorderedEquals([1, 3, 4]));
      expect(picks[1]!.outcome, BetOutcome.draw);
      expect(picks[1]!.odds, 1.2);
      expect(picks[3]!.outcome, BetOutcome.away);
      expect(picks[3]!.odds, 3.3);
      expect(picks[4]!.outcome, BetOutcome.home);
    },
  );

  testWidgets('reuse card is hidden on settled or already-closed tickets', (
    tester,
  ) async {
    tickets
      ..settled = [
        testTicket('t-won', status: TicketStatus.won, payout: 500),
      ]
      ..open = [
        Ticket(
          id: 't-closed-tips',
          status: TicketStatus.open,
          stake: 50,
          totalOdds: 2.0,
          potentialPayout: 100,
          createdAt: _now.subtract(const Duration(hours: 2)),
          nextKickoffAt: _now.add(const Duration(minutes: 1)),
          tips: [_tip(1, kickoffIn: const Duration(minutes: 1))],
        ),
      ];

    await open(tester, '/bets/t-won');
    expect(find.text(loc.ticket_reuse_title), findsNothing);

    GoRouter.of(
      tester.element(find.byType(Scaffold).first),
    ).go('/bets/t-closed-tips');
    await tester.pumpAndSettle();
    expect(find.text(loc.ticket_reuse_title), findsNothing);
  });
}
