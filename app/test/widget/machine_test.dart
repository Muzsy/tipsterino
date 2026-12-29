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
import 'package:tipsterino/src/features/home/presentation/screens/home_screen.dart';
import 'package:tipsterino/src/features/machine/data/machine_repository.dart';
import 'package:tipsterino/src/features/machine/domain/machine_round.dart';
import 'package:tipsterino/src/features/machine/presentation/screens/machine_screen.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';

final _now = DateTime.utc(2026, 12, 27, 12);

Map<String, dynamic> _match(
  int id, {
  String? mine,
  String? machine,
  String? result,
}) => {
  'fixture_id': id,
  'league_name': 'League',
  'home_team': 'Hosts$id',
  'away_team': 'Guests$id',
  'kickoff_at': '2026-12-27T17:00:00+00:00',
  'home_goals': result == null ? null : 2,
  'away_goals': result == null ? null : 1,
  'odds_home': 2.5,
  'odds_draw': 3.2,
  'odds_away': 2.8,
  'result': result,
  'my_outcome': mine,
  'their_outcome': machine,
};

Map<String, dynamic> _round({
  String closesAt = '2026-12-27T16:55:00+00:00',
  String? result,
  bool hasTipped = false,
  num mine = 0,
  num machine = 0,
  required List<Map<String, dynamic>> matches,
}) => {
  'round_id': 'r1',
  'closes_at': closesAt,
  'closed_at': result == null ? null : closesAt,
  'win_xp': 30,
  'my_points': mine,
  'machine_points': machine,
  'has_tipped': hasTipped,
  'result': result,
  'record': {'won': result == 'won' ? 1 : 0, 'draw': 0, 'lost': 0},
  'matches': matches,
};

Match _openMatch(int id, {Duration closesIn = const Duration(hours: 5)}) =>
    Match(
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

class _FakeMachine implements MachineRepository {
  Map<String, dynamic>? round;
  bool accepts = true;
  bool fails = false;
  int fetches = 0;
  final sent = <ChallengeTips>[];
  final games = <Map<String, dynamic>>[];
  final started = <(String, ChallengeTips)>[];
  Map<String, dynamic>? refusal;

  @override
  Future<List<MachineRound>> fetchGames() async =>
      games.map(MachineRound.fromMap).toList();

  @override
  Future<MachineGameAnswer> startGame({
    required String requestId,
    required ChallengeTips tips,
  }) async {
    started.add((requestId, tips));
    if (refusal case final refusal?) return MachineGameAnswer.fromMap(refusal);
    final game = {
      ..._round(
        hasTipped: true,
        matches: [
          for (final MapEntry(:key, :value) in tips.entries)
            _match(key, mine: value.name),
        ],
      ),
      'round_id': 'g1',
      'started_today': true,
    };
    games.add(game);
    return MachineGameAnswer.fromMap({'status': 'created', 'game': game});
  }

  @override
  Future<MachineRound?> fetch() async {
    fetches++;
    if (fails) throw Exception('offline');
    return round == null ? null : MachineRound.fromMap(round!);
  }

  @override
  Future<bool> submitTips(String roundId, ChallengeTips tips) async {
    sent.add(tips);
    if (accepts) {
      round!['has_tipped'] = true;
      for (final match in round!['matches'] as List<Map<String, dynamic>>) {
        match['my_outcome'] = tips[match['fixture_id']]!.name;
      }
    }
    return accepts;
  }
}

void main() {
  final loc = AppLocalizationsEn();
  late _FakeMachine machine;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    machine = _FakeMachine();
  });

  Future<void> pump(
    WidgetTester tester, {
    bool isEnabled = true,
    bool hasGames = false,
  }) async {
    tester.view.physicalSize = const Size(1320, 6000);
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
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({
              'machine_enabled': isEnabled ? 1 : 0,
              'machine_games_enabled': hasGames ? 1 : 0,
              'machine_games_per_day': 1,
              'machine_game_win_xp': 10,
              'challenge_min_matches': 3,
              'challenge_max_matches': 5,
            }),
          ),
          clockProvider.overrideWith((_) => Stream.value(_now)),
          machineRepositoryProvider.overrideWithValue(machine),
          upcomingMatchesProvider.overrideWith(
            (_) async => [for (var id = 1; id <= 3; id++) _openMatch(id)],
          ),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, [String? title]) async {
    await tester.tap(find.text(title ?? loc.machine_versus));
    await tester.pumpAndSettle();
  }

  VoidCallback? saveAction(WidgetTester tester) => tester
      .widget<FilledButton>(
        find.widgetWithText(FilledButton, loc.challenges_save),
      )
      .onPressed;

  testWidgets('tips on every match can be saved from the home screen', (
    tester,
  ) async {
    machine.round = _round(matches: [_match(1), _match(2)]);
    await pump(tester);
    await open(tester);

    await tester.tap(find.text('2.50').first);
    await tester.pumpAndSettle();
    expect(find.text(loc.teams_tip_all(1)), findsOneWidget);
    expect(saveAction(tester), isNull);

    await tester.tap(find.text('2.80').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.challenges_save));
    await tester.pumpAndSettle();
    expect(machine.sent, [
      {1: BetOutcome.home, 2: BetOutcome.away},
    ]);
    expect(find.text(loc.challenges_saved), findsOneWidget);
    expect(saveAction(tester), isNull, reason: 'nothing changed since');
    expect(find.text(loc.machine_name), findsNothing);
  });

  testWidgets('a round that closed in the meantime says so', (tester) async {
    machine
      ..round = _round(matches: [_match(1)])
      ..accepts = false;
    await pump(tester);
    await open(tester);
    await tester.tap(find.text('2.50'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.challenges_save));
    await tester.pumpAndSettle();
    expect(find.text(loc.machine_error_closed), findsOneWidget);
  });

  testWidgets('after closing both sides are shown, hidden until the kickoff', (
    tester,
  ) async {
    machine.round = _round(
      closesAt: '2026-12-27T11:00:00+00:00',
      hasTipped: true,
      mine: 2.5,
      matches: [
        _match(1, mine: 'home', machine: 'away', result: 'home'),
        _match(2, mine: 'draw'),
      ],
    );
    await pump(tester);
    await open(tester);
    expect(find.text(loc.teams_status_running(1)), findsOneWidget);
    expect(find.text(loc.challenges_score('2.50', '0.00')), findsOneWidget);
    expect(find.text(loc.challenges_hidden), findsOneWidget);
    expect(find.text(loc.challenges_save), findsNothing);
  });

  testWidgets('a finished round shows the result and the record', (
    tester,
  ) async {
    machine.round = _round(
      closesAt: '2026-12-26T11:00:00+00:00',
      result: 'won',
      hasTipped: true,
      mine: 2.5,
      matches: [_match(1, mine: 'home', machine: 'away', result: 'home')],
    );
    await pump(tester);
    // One sentence says it all.
    expect(find.text(loc.machine_versus), findsNothing);
    await open(tester, loc.machine_status_won_xp(30));
    expect(find.text(loc.machine_status_won_xp(30)), findsOneWidget);
    expect(find.text(loc.machine_record(1, 0, 0)), findsOneWidget);
    expect(find.text(loc.machine_says_lost), findsOneWidget);
  });

  testWidgets('hidden while switched off, without a round and after a missed '
      'one', (tester) async {
    machine.round = _round(matches: [_match(1)]);
    await pump(tester, isEnabled: false);
    expect(find.text(loc.machine_title), findsNothing);
    // Its address, typed into a browser, leads to the home screen.
    GoRouter.of(tester.element(find.byType(HomeScreen))).go('/machine');
    await tester.pumpAndSettle();
    expect(find.byType(MachineScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(machine.fetches, 0);

    machine.round = _round(
      closesAt: '2026-12-27T11:00:00+00:00',
      matches: [_match(1)],
    );
    await tester.pumpWidget(const SizedBox());
    await pump(tester);
    expect(find.text(loc.machine_title), findsNothing);

    machine.round = null;
    await tester.pumpWidget(const SizedBox());
    await pump(tester);
    expect(find.text(loc.machine_title), findsNothing);
  });

  testWidgets('a failed load is not silent', (tester) async {
    machine
      ..round = _round(matches: [_match(1)])
      ..fails = true;
    await pump(tester);
    expect(find.text(loc.machine_title), findsOneWidget);
    expect(find.text(loc.machine_versus), findsNothing);
  });

  testWidgets('without a round of the week a game can be started on chosen '
      'matches', (tester) async {
    await pump(tester, hasGames: true);
    await tester.tap(find.text(loc.play_machine_any_time));
    await tester.pumpAndSettle();
    expect(find.text(loc.machine_none), findsOneWidget);
    await tester.tap(find.text(loc.highlight_do_machine));
    await tester.pumpAndSettle();
    expect(find.text(loc.machine_choose(3, 5)), findsOneWidget);
    expect(find.textContaining(loc.machine_game_rules_win(10)), findsOneWidget);

    final start = find.widgetWithText(FilledButton, loc.machine_start);
    Finder homeOdds(int id) => find.text('$id.10');
    await tester.tap(homeOdds(1));
    await tester.tap(homeOdds(2));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(start).onPressed, isNull);
    await tester.tap(homeOdds(3));
    await tester.pumpAndSettle();

    // A refusal keeps the choice, and the next try is the same request.
    machine.refusal = {
      'status': 'rejected',
      'reason': 'too_many_games',
      'limit': 5,
    };
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.text(loc.machine_error_limit(5)), findsOneWidget);
    machine.refusal = null;
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(machine.started, hasLength(2));
    expect(machine.started.first.$1, machine.started.last.$1);
    expect(machine.started.last.$2.keys, [1, 2, 3]);

    // The game opens, and back leads to the list with it.
    expect(find.text(loc.challenges_save), findsOneWidget);
    expect(find.text(loc.highlight_do_machine), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.chevron_right), findsWidgets);
    // That was the one of today.
    expect(find.text(loc.machine_games_used), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, loc.highlight_do_machine),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('chosen games stay hidden while switched off', (tester) async {
    machine.round = _round(matches: [_match(1)]);
    await pump(tester);
    await open(tester);
    expect(find.text(loc.machine_games_title), findsNothing);
    GoRouter.of(tester.element(find.byType(MachineScreen))).go('/machine/new');
    await tester.pumpAndSettle();
    expect(find.text(loc.machine_start), findsNothing);
  });
}
