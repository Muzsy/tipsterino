import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/features/bets/domain/ticket.dart';
import 'package:tipsterino/src/features/bets/presentation/state/tickets_providers.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/state/leagues_providers.dart';

/// Up to 3 open tickets, the one with the nearest kickoff first.
final homeOpenTicketsProvider = FutureProvider.autoDispose<List<Ticket>>((
  ref,
) async {
  ref.keepBetweenPages();
  return await ref
          .watch(ticketsRepositoryProvider)
          ?.fetchPage(settled: false, limit: 3) ??
      const [];
});

/// The ticket that was settled last.
final homeLastSettledProvider = FutureProvider.autoDispose<Ticket?>((
  ref,
) async {
  ref.keepBetweenPages();
  return (await ref
          .watch(ticketsRepositoryProvider)
          ?.fetchPage(settled: true, limit: 1))
      ?.firstOrNull;
});

/// Whether the result is new enough for the home screen.
bool isRecentResult(Ticket ticket, DateTime now) {
  final settledAt = ticket.settledAt;
  return settledAt != null &&
      now.difference(settledAt) <= const Duration(days: 3);
}

/// The first 3 of today's matches that have not started yet. Matches of other
/// leagues only fill the places that the own leagues leave empty.
List<Match> nextMatchesToday(
  List<Match> matches,
  DateTime now,
  LeagueSplit split,
) {
  final today = DateUtils.dateOnly(now.toLocal());
  final left = [
    for (final match in matches)
      if (match.localDay == today && match.kickoffAt.isAfter(now)) match,
  ]..sort((a, b) => a.kickoffAt.compareTo(b.kickoffAt));
  final (:own, :others, :extra) = split.split(left);
  return [...own, ...others, ...extra].take(3).toList()
    ..sort((a, b) => a.kickoffAt.compareTo(b.kickoffAt));
}
