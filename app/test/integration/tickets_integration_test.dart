@Tags(['live-supabase'])
library;

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/data/tickets_repository.dart';
import 'package:tipsterino/src/features/bets/domain/submit_result.dart';
import 'package:tipsterino/src/features/bets/domain/ticket.dart';
import 'package:tipsterino/src/features/matches/data/matches_repository.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/wallet/data/wallet_repository.dart';
import 'package:tipsterino/src/features/wallet/domain/coin_transaction.dart';

import '../support/live_supabase.dart';

/// Expects the sync-fixtures function to have loaded the sample matches.
void main() {
  final suffix = Random().nextInt(1 << 32).toRadixString(36);
  final isDenied = throwsA(
    isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
  );
  late LiveUser user;
  late LiveUser other;
  late TicketsRepository tickets;
  late List<BetPick> picks;

  setUpAll(() async {
    user = await LiveUser.register('ticket_a_$suffix');
    other = await LiveUser.register('ticket_b_$suffix');
    tickets = SupabaseTicketsRepository(user.client);
    await user.client.rpc<dynamic>('grant_signup_bonus_if_eligible');

    final now = DateTime.now().add(const Duration(minutes: 5));
    final matches = await SupabaseMatchesRepository(
      user.client,
    ).fetchUpcoming();
    picks = [
      for (final match in matches.where(
        (match) => match.availabilityAt(now) == MatchAvailability.open,
      ))
        BetPick(
          fixtureId: match.id,
          outcome: BetOutcome.home,
          odds: match.odds!.home,
          homeTeam: match.homeTeam,
          awayTeam: match.awayTeam,
          kickoffAt: match.kickoffAt,
          bettingClosesAt: match.bettingClosesAt,
        ),
    ];
    expect(picks.length, greaterThan(3), reason: 'sample matches are missing');
  });
  tearDownAll(() async {
    await user.client.dispose();
    await other.client.dispose();
  });

  BetSlip slip(List<BetPick> picks, int stake) => BetSlip(
    picks: {for (final pick in picks) pick.fixtureId: pick},
    stake: stake,
    pendingRequestId: newRequestId(),
  );

  test('two parallel sends of a slip give one ticket and one stake', () async {
    final sent = slip(picks.take(3).toList(), 100);
    final answers = await Future.wait([
      tickets.submit(sent),
      tickets.submit(sent),
    ]);
    final ids = {
      for (final answer in answers) (answer as SubmitAccepted).ticketId,
    };
    expect(ids, hasLength(1));

    final ticket = (await tickets.fetch(ids.single))!;
    expect(ticket.status, TicketStatus.open);
    expect(ticket.stake, 100);
    expect(ticket.tips, hasLength(3));
    // The app shows the same winnings before submitting as the server records.
    expect(ticket.potentialPayout, sent.payout());

    final wallet = WalletRepository(user.client);
    expect(await wallet.fetchBalance(), 400);
    final stake = (await wallet.fetchTransactions(limit: 1)).single;
    expect(stake.type, CoinTransactionType.stake);
    expect(stake.amount, -100);
    expect(stake.ticketId, ticket.id);
  });

  test('refusals keep the balance and say what to do', () async {
    final forged = picks.first.withOdds(500);
    final odds = await tickets.submit(slip([forged], 10));
    final problem = (odds as TipsUnavailable).problems[forged.fixtureId];
    expect((problem as OddsChanged).newOdds, picks.first.odds);

    final balance = await tickets.submit(slip([picks.first], 401));
    expect((balance as InsufficientBalance).balance, 400);
    final stake = await tickets.submit(slip([picks.first], 9));
    expect((stake as StakeOutOfRange).min, 10);

    expect(await WalletRepository(user.client).fetchBalance(), 400);
  });

  test('a page continues after the last ticket', () async {
    await tickets.submit(slip([picks[1]], 10));
    final all = await tickets.fetchPage(settled: false, limit: 20);
    expect(all, hasLength(2));
    final first = await tickets.fetchPage(settled: false, limit: 1);
    final second = await tickets.fetchPage(
      settled: false,
      limit: 1,
      after: first.single,
    );
    expect(
      [first.single.id, second.single.id],
      [for (final ticket in all) ticket.id],
    );
    expect(await tickets.fetchPage(settled: true, limit: 20), isEmpty);
  });

  test('a ticket cannot be read or made by someone else', () async {
    final mine = await tickets.fetchPage(settled: false, limit: 1);
    final others = SupabaseTicketsRepository(other.client);
    expect(await others.fetch(mine.single.id), isNull);
    expect(await others.fetchPage(settled: false, limit: 20), isEmpty);

    // There is no parameter for the user or for a result.
    await expectLater(
      other.client.rpc<dynamic>(
        'submit_ticket',
        params: {
          'p_user_id': user.id,
          'p_request_id': newRequestId(),
          'p_stake': 10,
          'p_tips': <Object>[],
        },
      ),
      throwsA(isA<PostgrestException>()),
    );
    await expectLater(
      user.client.rpc<dynamic>(
        'submit_ticket',
        params: {
          'p_request_id': newRequestId(),
          'p_stake': 10,
          'p_tips': [
            {
              'fixture_id': picks.first.fixtureId,
              'outcome': 'home',
              'odds': picks.first.odds,
              'status': 'won',
            },
          ],
        },
      ),
      throwsA(isA<PostgrestException>().having((e) => e.code, 'code', '22023')),
    );
  });

  test('guests and direct writes are refused', () async {
    final guest = createLiveSupabaseClient();
    addTearDown(guest.dispose);
    final guestAnswer = await SupabaseTicketsRepository(
      guest,
    ).submit(slip([picks.first], 10));
    expect(guestAnswer, isA<SubmitFailed>());

    for (final table in ['tickets', 'ticket_tips']) {
      await expectLater(user.client.from(table).select(), isDenied);
    }
    await expectLater(
      user.client
          .from('tickets')
          .update({'status': 'won', 'payout': 9999})
          .eq('user_id', user.id),
      isDenied,
    );
  });
}
