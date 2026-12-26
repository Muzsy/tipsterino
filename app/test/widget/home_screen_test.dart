import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/domain/ticket.dart';
import 'package:tipsterino/src/features/bets/presentation/state/tickets_providers.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/ticket_card.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/matches/data/matches_repository.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/wallet/application/wallet_providers.dart';

import '../support/test_event.dart';
import '../support/fake_profile_repository.dart';
import '../support/fake_tickets_repository.dart';
import '../support/fake_wallet_repository.dart';

class _FakeMatches implements MatchesRepository {
  _FakeMatches(this.matches);

  final List<Match> matches;

  @override
  Future<List<Match>> fetchUpcoming() async => matches;
}

void main() {
  final loc = AppLocalizationsEn();
  final now = DateTime(2026, 12, 27, 12);
  late FakeTicketsRepository tickets;

  Match match(int id, DateTime kickoffAt) => Match(
    id: id,
    leagueId: 1,
    leagueName: 'League',
    leagueSortOrder: 1,
    kickoffAt: kickoffAt,
    bettingClosesAt: kickoffAt,
    homeTeam: 'Home$id',
    awayTeam: 'Away',
    odds: null,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tickets = FakeTicketsRepository();
  });

  Future<void> pump(
    WidgetTester tester, {
    AuthStatus status = AuthStatus.authenticated,
  }) async {
    tester.view.physicalSize = const Size(1200, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: AuthViewState(status: status),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          clockProvider.overrideWith((_) => Stream.value(now)),
          profileRepositoryProvider.overrideWithValue(
            FakeProfileRepository(testProfile()),
          ),
          walletRepositoryProvider.overrideWithValue(
            FakeWalletRepository(balance: 700),
          ),
          ticketsRepositoryProvider.overrideWithValue(tickets),
          unreadEventsProvider.overrideWith(
            (_) => Stream.value([
              for (var i = 0; i < 4; i++)
                testEvent('$i', type: 'task_completed'),
            ]),
          ),
          matchesRepositoryProvider.overrideWithValue(
            _FakeMatches([
              match(1, now.add(const Duration(hours: 5))),
              match(2, now.add(const Duration(hours: 1))),
              match(3, now.add(const Duration(hours: 2))),
              match(4, now.add(const Duration(hours: 3))),
              match(5, now.add(const Duration(days: 1))),
              match(6, now.subtract(const Duration(minutes: 1))),
            ]),
          ),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows who is signed in, the tickets and the next matches', (
    tester,
  ) async {
    tickets
      ..open = [for (var i = 0; i < 4; i++) testTicket('open$i')]
      ..settled = [testTicket('won', status: TicketStatus.won, payout: 321)];
    await pump(tester);

    expect(find.text('nick_me'), findsOneWidget);
    expect(find.text('700 TippCoins'), findsOneWidget);
    expect(find.byTooltip(loc.home_unread_events(4)), findsOneWidget);
    expect(find.text(loc.home_last_result), findsOneWidget);
    expect(find.byType(TicketCard), findsNWidgets(3 + 1));
    expect(find.text('321 TippCoins'), findsOneWidget);

    // The first 3 of today that have not started, by kickoff.
    final tops = [
      for (final id in [2, 3, 4]) tester.getTopLeft(find.text('Home$id')).dy,
    ];
    expect(tops, [...tops]..sort());
    for (final id in [1, 5, 6]) {
      expect(find.text('Home$id'), findsNothing);
    }
  });

  testWidgets('empty blocks and old results are left out', (tester) async {
    tickets.settled = [
      Ticket(
        id: 'old',
        status: TicketStatus.lost,
        stake: 1,
        totalOdds: 2,
        potentialPayout: 2,
        payout: 0,
        createdAt: now,
        settledAt: now.subtract(const Duration(days: 3, minutes: 1)),
        nextKickoffAt: now,
        tips: const [],
      ),
    ];
    await pump(tester);
    expect(find.text(loc.home_open_tickets), findsNothing);
    expect(find.text(loc.home_last_result), findsNothing);
  });

  testWidgets('a failed block leaves the others usable', (tester) async {
    tickets.fails = true;
    await pump(tester);
    expect(find.text(loc.home_block_error), findsNWidgets(2));
    expect(find.text('Home2'), findsOneWidget);

    tickets
      ..fails = false
      ..open = [testTicket('open')];
    await tester.tap(find.text(loc.common_retry).first);
    await tester.pumpAndSettle();
    expect(find.byType(TicketCard), findsOneWidget);
    expect(find.text(loc.home_block_error), findsOneWidget);
  });

  testWidgets('a guest sees the introduction and the matches', (tester) async {
    await pump(tester, status: AuthStatus.unauthenticated);
    expect(find.text(loc.home_guest_intro), findsOneWidget);
    expect(find.text('Home2'), findsOneWidget);
    expect(find.text('nick_me'), findsNothing);
    expect(find.text(loc.home_open_tickets), findsNothing);
  });
}
