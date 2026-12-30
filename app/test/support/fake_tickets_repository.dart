import 'dart:async';

import 'package:tipsterino/src/features/bets/data/tickets_repository.dart';
import 'package:tipsterino/src/features/bets/domain/bet_pick.dart';
import 'package:tipsterino/src/features/bets/domain/bet_slip.dart';
import 'package:tipsterino/src/features/bets/domain/submit_result.dart';
import 'package:tipsterino/src/features/bets/domain/ticket.dart';

BetPick testPick(
  int id, {
  double odds = 2,
  BetOutcome outcome = BetOutcome.home,
  String home = 'Home',
  DateTime? closesAt,
}) {
  final closing = closesAt ?? DateTime.utc(2100);
  return BetPick(
    fixtureId: id,
    outcome: outcome,
    odds: odds,
    homeTeam: '$home $id',
    awayTeam: 'Away $id',
    kickoffAt: closing.add(const Duration(minutes: 2)),
    bettingClosesAt: closing,
  );
}

Ticket testTicket(
  String id, {
  TicketStatus status = TicketStatus.open,
  int? payout,
  DateTime? kickoffAt,
}) {
  final kickoff = kickoffAt ?? DateTime.utc(2100);
  return Ticket(
    id: id,
    status: status,
    stake: 100,
    totalOdds: 13.209,
    potentialPayout: 1320,
    payout: payout,
    createdAt: DateTime.utc(2026, 12, 25),
    settledAt: payout == null ? null : DateTime.utc(2026, 12, 26),
    nextKickoffAt: kickoff,
    tips: [
      TicketTip(
        fixtureId: 1,
        leagueName: 'NB I',
        homeTeam: 'Paks',
        awayTeam: 'MTK',
        kickoffAt: kickoff,
        outcome: BetOutcome.draw,
        odds: 13.209,
        status: payout == null ? TipStatus.open : TipStatus.voided,
        homeGoals: payout == null ? null : 1,
        awayGoals: payout == null ? null : 1,
      ),
    ],
  );
}

/// Answers submissions from [answers] in order; an [Exception] is thrown.
class FakeTicketsRepository implements TicketsRepository {
  final List<Object> answers = [];
  final List<BetSlip> submitted = [];
  List<Ticket> open = [];
  List<Ticket> settled = [];
  bool fails = false;

  /// Holds back the pages that are asked for meanwhile, with the tickets of now.
  Completer<void>? gate;

  @override
  Future<SubmitResult> submit(BetSlip slip) async {
    submitted.add(slip);
    final answer = answers.removeAt(0);
    if (answer is SubmitResult) return answer;
    throw answer;
  }

  @override
  Future<List<Ticket>> fetchPage({
    required bool settled,
    required int limit,
    Ticket? after,
  }) async {
    if (fails) throw Exception('offline');
    final all = settled ? this.settled : open;
    final start = after == null ? 0 : all.indexOf(after) + 1;
    final page = all.skip(start).take(limit).toList();
    await gate?.future;
    return page;
  }

  @override
  Future<Ticket?> fetch(String id) async {
    if (fails) throw Exception('offline');
    return [...open, ...settled].where((ticket) => ticket.id == id).firstOrNull;
  }
}
