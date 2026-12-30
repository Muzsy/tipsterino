import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/app/router/app_router.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/domain/submit_result.dart';
import 'package:tipsterino/src/features/bets/domain/ticket.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/screens/bet_slip_screen.dart';
import 'package:tipsterino/src/features/bets/presentation/screens/bets_screen.dart';
import 'package:tipsterino/src/features/bets/presentation/screens/ticket_screen.dart';
import 'package:tipsterino/src/features/bets/presentation/state/ticket_submission_provider.dart';
import 'package:tipsterino/src/features/bets/presentation/state/tickets_providers.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/ticket_paper.dart';
import 'package:tipsterino/src/features/home/presentation/state/home_providers.dart';
import 'package:tipsterino/src/features/wallet/application/wallet_providers.dart';
import 'package:tipsterino/src/features/wallet/domain/coin_transaction.dart';

import '../support/fake_tickets_repository.dart';
import '../support/fake_wallet_repository.dart';

const _settings = AppSettings({
  'stake_min': 10,
  'stake_max': 500,
  'payout_max': 100000,
  'ticket_max_tips': 12,
});

void main() {
  late AppLocalizations loc;
  late FakeTicketsRepository tickets;
  late FakeWalletRepository wallet;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    loc = await AppLocalizations.delegate.load(const Locale('hu'));
    tickets = FakeTicketsRepository();
    wallet = FakeWalletRepository(balance: 300);
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    required String location,
    List<BetPick> picks = const [],
    int? stake,
    bool isGuest = false,
  }) async {
    tester.view.physicalSize = const Size(1200, 3300);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: AuthViewState(
                status: isGuest
                    ? AuthStatus.unauthenticated
                    : AuthStatus.authenticated,
              ),
              autoListen: false,
            ),
          ),
          currentUserIdProvider.overrideWithValue(isGuest ? null : 'user'),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appLocaleProvider.overrideWithValue(const Locale('hu')),
          appSettingsProvider.overrideWith((_) async => _settings),
          walletRepositoryProvider.overrideWithValue(wallet),
          ticketsRepositoryProvider.overrideWithValue(tickets),
          submissionRetryDelaysProvider.overrideWithValue(const [
            Duration(seconds: 1),
          ]),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TipsterinoApp)),
    );
    final slip = container.read(betSlipProvider.notifier);
    for (final pick in picks) {
      await slip.toggle(pick);
    }
    await slip.setStake(stake);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
    return container;
  }

  Finder button(String label) => find.widgetWithText(FilledButton, label);
  bool isEnabled(WidgetTester tester, String label) =>
      tester.widget<FilledButton>(button(label)).enabled;

  testWidgets('submits the slip, opens the ticket and empties the slip', (
    tester,
  ) async {
    tickets
      ..answers.add(const SubmitAccepted('t1'))
      ..open = [testTicket('t1')];
    final container = await pumpApp(
      tester,
      location: '/matches/slip',
      picks: [
        testPick(1, odds: 1.85),
        testPick(2, odds: 2.10),
        testPick(3, odds: 3.40),
      ],
    );
    expect(isEnabled(tester, loc.bet_slip_submit), isFalse);
    expect(find.text('300 TippCoin'), findsOneWidget);

    await tester.tap(find.widgetWithText(ActionChip, '100'));
    await tester.pumpAndSettle();
    expect(find.text('13,21'), findsOneWidget);
    expect(find.text(loc.coins(1320)), findsOneWidget);

    final balanceCalls = wallet.balanceCalls;
    await tester.tap(button(loc.bet_slip_submit));
    await tester.pumpAndSettle();

    expect(find.byType(TicketScreen), findsOneWidget);
    expect(find.text('Paks – MTK'), findsOneWidget);
    expect(tickets.submitted.single.stake, 100);
    expect(container.read(betSlipProvider).picks, isEmpty);
    container.read(walletBalanceProvider);
    expect(wallet.balanceCalls, greaterThan(balanceCalls));

    // Back leads to the ticket list, not to the empty slip.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(BetsScreen), findsOneWidget);
  });

  testWidgets('a list that was loading before the submission is not used', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      location: '/home',
      picks: [testPick(1)],
      stake: 100,
    );
    final slowAnswer = tickets.gate = Completer();
    container.read(goRouterProvider).go('/bets');
    await tester.pump(const Duration(milliseconds: 500));
    tickets.gate = null;
    container.read(goRouterProvider).go('/matches/slip');
    await tester.pumpAndSettle();

    tickets
      ..answers.add(const SubmitAccepted('t1'))
      ..open = [testTicket('t1')];
    await tester.tap(button(loc.bet_slip_submit));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pump(const Duration(milliseconds: 500));
    slowAnswer.complete();
    await tester.pumpAndSettle();
    expect(find.byType(BetsScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('t1')), findsOneWidget);
  });

  testWidgets('the home page has the new ticket at once', (tester) async {
    final container = await pumpApp(
      tester,
      location: '/matches/slip',
      picks: [testPick(1)],
      stake: 100,
    );
    expect(container.read(homeOpenTicketsProvider).requireValue, isEmpty);
    tickets
      ..answers.add(const SubmitAccepted('t1'))
      ..open = [testTicket('t1')];
    await tester.tap(button(loc.bet_slip_submit));
    await tester.pumpAndSettle();
    container.read(goRouterProvider).go('/home');
    await tester.pumpAndSettle();
    expect(container.read(homeOpenTicketsProvider).requireValue, hasLength(1));
  });

  testWidgets('the stake is checked against the limits and the balance', (
    tester,
  ) async {
    await pumpApp(tester, location: '/matches/slip', picks: [testPick(1)]);

    for (final (stake, error) in [
      ('9', loc.bet_slip_stake_range('10', '500')),
      ('501', loc.bet_slip_stake_range('10', '500')),
      ('301', loc.bet_slip_low_balance('300 TippCoin')),
    ]) {
      await tester.enterText(find.byType(TextField), stake);
      await tester.pumpAndSettle();
      expect(find.text(error), findsOneWidget, reason: stake);
      expect(isEnabled(tester, loc.bet_slip_submit), isFalse);
    }

    await tester.tap(find.widgetWithText(ActionChip, loc.bet_slip_stake_max));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '300'), findsOneWidget);
    expect(isEnabled(tester, loc.bet_slip_submit), isTrue);
  });

  testWidgets('low odds raise the lowest stake until the ticket can profit', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      location: '/matches/slip',
      picks: [testPick(1, odds: 1.08)],
      stake: 10,
    );
    expect(find.text(loc.bet_slip_stake_no_profit('13')), findsOneWidget);
    expect(isEnabled(tester, loc.bet_slip_submit), isFalse);

    await tester.tap(find.widgetWithText(ActionChip, '13'));
    await tester.pumpAndSettle();
    expect(find.text(loc.bet_slip_stake_range('13', '500')), findsOneWidget);
    expect(find.text(loc.coins(14)), findsOneWidget);
    expect(isEnabled(tester, loc.bet_slip_submit), isTrue);

    // Another match raises the total odds, and the general limit is back.
    await container.read(betSlipProvider.notifier).toggle(testPick(2));
    await container.read(betSlipProvider.notifier).setStake(10);
    await tester.pumpAndSettle();
    expect(find.text(loc.bet_slip_stake_range('10', '500')), findsOneWidget);
    expect(isEnabled(tester, loc.bet_slip_submit), isTrue);
  });

  testWidgets('odds that drop during the submission can raise the stake', (
    tester,
  ) async {
    tickets.answers.addAll(const [
      TipsUnavailable({1: OddsChanged(1.08)}),
      StakeOutOfRange(min: 13, max: 500),
    ]);
    await pumpApp(
      tester,
      location: '/matches/slip',
      picks: [testPick(1, odds: 1.10)],
      stake: 10,
    );
    await tester.tap(button(loc.bet_slip_submit));
    await tester.pumpAndSettle();
    await tester.tap(button(loc.odds_change_accept));
    await tester.pumpAndSettle();
    expect(find.text(loc.bet_slip_stake_no_profit('13')), findsOneWidget);
    expect(isEnabled(tester, loc.bet_slip_submit), isFalse);
  });

  testWidgets('changed odds need approval before a ticket is created', (
    tester,
  ) async {
    const changed = TipsUnavailable({1: OddsChanged(1.5)});
    tickets
      ..answers.addAll([changed, changed, const SubmitAccepted('t1')])
      ..open = [testTicket('t1')];
    await pumpApp(
      tester,
      location: '/matches/slip',
      picks: [testPick(1), testPick(2)],
      stake: 100,
    );

    await tester.tap(button(loc.bet_slip_submit));
    await tester.pumpAndSettle();
    expect(find.text('2,00 → 1,50'), findsOneWidget);
    await tester.tap(find.text(loc.odds_change_cancel));
    await tester.pumpAndSettle();
    expect(tickets.submitted, hasLength(1));
    expect(find.text(loc.bet_slip_tip_changed('2,00', '1,50')), findsOneWidget);

    await tester.tap(button(loc.bet_slip_submit));
    await tester.pumpAndSettle();
    await tester.tap(button(loc.odds_change_accept));
    await tester.pumpAndSettle();
    expect(tickets.submitted, hasLength(3));
    expect(tickets.submitted[2].picks[1]!.odds, 1.5);
    expect(tickets.submitted[2].picks[2]!.odds, 2);
    expect(
      tickets.submitted[2].pendingRequestId,
      isNot(tickets.submitted[1].pendingRequestId),
    );
    expect(find.byType(TicketScreen), findsOneWidget);
  });

  testWidgets('a closed match blocks the submission until it is removed', (
    tester,
  ) async {
    tickets.answers.add(const TipsUnavailable({2: TipClosed()}));
    await pumpApp(
      tester,
      location: '/matches/slip',
      picks: [
        testPick(1, closesAt: DateTime.utc(2020)),
        testPick(2),
        testPick(3),
      ],
      stake: 100,
    );
    expect(find.text(loc.bet_slip_tip_closed), findsOneWidget);
    expect(isEnabled(tester, loc.bet_slip_submit), isFalse);

    await tester.tap(find.byTooltip(loc.bet_slip_remove).first);
    await tester.pumpAndSettle();
    expect(find.text(loc.bet_slip_tip_closed), findsNothing);

    // The server may know about a closing that the app does not.
    await tester.tap(button(loc.bet_slip_submit));
    await tester.pumpAndSettle();
    expect(find.text(loc.bet_slip_tip_closed), findsOneWidget);
    expect(isEnabled(tester, loc.bet_slip_submit), isFalse);

    // Changing the stake does not lift the block, removing the match does.
    await tester.enterText(find.byType(TextField), '50');
    await tester.pumpAndSettle();
    expect(isEnabled(tester, loc.bet_slip_submit), isFalse);
    await tester.tap(find.byTooltip(loc.bet_slip_remove).first);
    await tester.pumpAndSettle();
    expect(isEnabled(tester, loc.bet_slip_submit), isTrue);
  });

  testWidgets('stale odds can be tried again', (tester) async {
    tickets.answers.add(const TipsUnavailable({1: OddsStale()}));
    await pumpApp(
      tester,
      location: '/matches/slip',
      picks: [testPick(1)],
      stake: 100,
    );
    await tester.tap(button(loc.bet_slip_submit));
    await tester.pumpAndSettle();
    expect(find.text(loc.bet_slip_tip_stale), findsOneWidget);
    expect(isEnabled(tester, loc.bet_slip_submit), isTrue);
  });

  testWidgets('a balance spent on another phone is shown at the stake', (
    tester,
  ) async {
    tickets.answers.add(const InsufficientBalance(20));
    await pumpApp(
      tester,
      location: '/matches/slip',
      picks: [testPick(1)],
      stake: 100,
    );
    wallet.balance = 20;
    await tester.tap(button(loc.bet_slip_submit));
    await tester.pumpAndSettle();
    expect(find.text(loc.bet_slip_low_balance('20 TippCoin')), findsOneWidget);

    await tester.enterText(find.byType(TextField), '20');
    await tester.pumpAndSettle();
    expect(isEnabled(tester, loc.bet_slip_submit), isTrue);
  });

  testWidgets('a lost answer is asked again with the same request', (
    tester,
  ) async {
    final offline = Exception('offline');
    tickets
      ..answers.addAll([offline, offline, const SubmitAccepted('t1')])
      ..open = [testTicket('t1')];
    await pumpApp(
      tester,
      location: '/matches/slip',
      picks: [testPick(1)],
      stake: 100,
    );

    await tester.tap(button(loc.bet_slip_submit));
    await tester.pump();
    await tester.pump();
    expect(find.text(loc.bet_slip_checking), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text(loc.bet_slip_unconfirmed), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);

    await tester.tap(button(loc.bet_slip_check_again));
    await tester.pumpAndSettle();
    expect(find.byType(TicketScreen), findsOneWidget);
    expect(tickets.submitted, hasLength(3));
    expect({
      for (final slip in tickets.submitted) slip.pendingRequestId,
    }, hasLength(1));
  });

  testWidgets('a guest builds a slip and is asked to sign in', (tester) async {
    final container = await pumpApp(
      tester,
      location: '/matches/slip',
      picks: [testPick(1)],
      isGuest: true,
    );
    expect(find.byType(BetSlipScreen), findsOneWidget);
    expect(find.text(loc.bet_slip_submit), findsNothing);

    await tester.tap(button(loc.logInButton));
    await tester.pumpAndSettle();
    final router = container.read(goRouterProvider);
    expect(router.state.uri.toString(), '/auth/login?from=%2Fmatches%2Fslip');
    expect(container.read(betSlipProvider).picks.keys, [1]);
  });

  testWidgets('signing in returns to the slip', (tester) async {
    await pumpApp(
      tester,
      location: '/auth/login?from=%2Fmatches%2Fslip',
      picks: [testPick(1)],
    );
    expect(find.byType(BetSlipScreen), findsOneWidget);
  });

  testWidgets('the ticket list: both tabs, details, paging', (tester) async {
    tickets
      ..open = [
        testTicket(
          'soon',
          kickoffAt: DateTime.now().add(const Duration(days: 2, hours: 3)),
        ),
        testTicket('running', kickoffAt: DateTime.utc(2020)),
        for (var i = 0; i < 43; i++) testTicket('more$i'),
      ]
      ..settled = [testTicket('won', status: TicketStatus.won, payout: 777)];
    final container = await pumpApp(tester, location: '/bets');

    expect(find.text(loc.ticket_starts_in_days(2, 2)), findsOneWidget);
    expect(find.text(loc.ticket_waiting_for_result), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('more42')),
      1000,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(container.read(ticketListProvider(false)).items, hasLength(45));

    await tester.tap(find.text(loc.tickets_tab_settled));
    await tester.pumpAndSettle();
    expect(find.text('777 TippCoin'), findsOneWidget);
    await tester.tap(find.text('777 TippCoin'));
    await tester.pumpAndSettle();
    expect(find.text(loc.ticket_id('won')), findsOneWidget);
    expect(find.textContaining(loc.ticket_tip_result(1, 1)), findsOneWidget);
    expect(find.text(loc.tip_status_void), findsOneWidget);
  });

  testWidgets('the ticket list: error, retry, empty state', (tester) async {
    tickets.fails = true;
    await pumpApp(tester, location: '/bets');
    expect(find.text(loc.tickets_load_error), findsOneWidget);

    tickets.fails = false;
    await tester.tap(button(loc.common_retry));
    await tester.pumpAndSettle();
    expect(find.text(loc.tickets_empty_open), findsOneWidget);
  });

  testWidgets('a ticket shows how each of its tips went', (tester) async {
    TicketTip tip(int id, TipStatus status) => TicketTip(
      fixtureId: id,
      leagueName: 'NB I',
      homeTeam: 'Home $id',
      awayTeam: 'Away $id',
      kickoffAt: DateTime.utc(2026, 12, 25),
      outcome: BetOutcome.home,
      odds: 2,
      status: status,
    );
    Ticket ticket(String id, TicketStatus status, List<TipStatus> tips) =>
        Ticket(
          id: id,
          status: status,
          stake: 100,
          totalOdds: 4,
          potentialPayout: 400,
          payout: status == TicketStatus.open ? null : 0,
          createdAt: DateTime.utc(2026, 12, 25),
          settledAt: status == TicketStatus.open
              ? null
              : DateTime.utc(2026, 12, 26),
          nextKickoffAt: DateTime.utc(2100),
          tips: [for (final (i, status) in tips.indexed) tip(i, status)],
        );
    tickets
      ..open = [
        ticket('open', TicketStatus.open, [
          TipStatus.won,
          for (var i = 0; i < 7; i++) TipStatus.open,
        ]),
      ]
      ..settled = [
        ticket('lost', TicketStatus.lost, [TipStatus.won, TipStatus.lost]),
      ];
    await pumpApp(tester, location: '/bets');
    expect(find.text(loc.ticket_tips_won(1)), findsOneWidget);
    expect(find.byType(TipMark), findsNWidgets(6));
    expect(find.text('+2'), findsOneWidget);

    await tester.tap(find.text(loc.tickets_tab_settled));
    await tester.pumpAndSettle();
    expect(find.text(loc.ticket_tips_won_of(1, 2)), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Home 1 – Away 1: ${loc.tip_status_lost}')),
      findsOneWidget,
    );
  });

  testWidgets('an unknown ticket and a failed load are told apart', (
    tester,
  ) async {
    tickets.fails = true;
    await pumpApp(tester, location: '/bets/other');
    expect(find.text(loc.ticket_load_error), findsOneWidget);

    tickets.fails = false;
    await tester.tap(button(loc.common_retry));
    await tester.pumpAndSettle();
    expect(find.text(loc.ticket_not_found), findsOneWidget);
  });

  testWidgets('a stake among the movements opens its ticket', (tester) async {
    tickets.open = [testTicket('t1')];
    wallet.rows = [
      CoinTransaction(
        id: 1,
        type: CoinTransactionType.stake,
        amount: -100,
        balanceAfter: 300,
        createdAt: DateTime.utc(2026, 12, 25),
        referenceId: 't1',
      ),
    ];
    await pumpApp(tester, location: '/home');
    await tester.tap(find.text('300 TippCoin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.wallet_type_stake));
    await tester.pumpAndSettle();
    expect(find.text(loc.ticket_id('t1')), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(loc.wallet_transactions_title), findsOneWidget);
  });
}
