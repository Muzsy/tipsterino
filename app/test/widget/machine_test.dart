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

class _FakeMachine implements MachineRepository {
  Map<String, dynamic>? round;
  bool accepts = true;
  bool fails = false;
  int fetches = 0;
  final sent = <ChallengeTips>[];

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

  Future<void> pump(WidgetTester tester, {bool isEnabled = true}) async {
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
            (_) async => AppSettings({'machine_enabled': isEnabled ? 1 : 0}),
          ),
          clockProvider.overrideWith((_) => Stream.value(_now)),
          machineRepositoryProvider.overrideWithValue(machine),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text(loc.machine_versus));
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
    await open(tester);
    expect(find.text(loc.machine_status_won_xp(30)), findsOneWidget);
    expect(find.text(loc.machine_record(1, 0, 0)), findsOneWidget);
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
}
