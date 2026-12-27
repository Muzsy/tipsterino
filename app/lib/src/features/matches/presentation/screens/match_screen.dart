import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/widgets/content_width.dart';

import '../../domain/match_details.dart';
import '../state/match_details_providers.dart';
import '../state/matches_providers.dart';
import '../widgets/match_card.dart';
import '../widgets/match_frame.dart';
import '../widgets/match_sections.dart';

/// Page of a match: before the kickoff its odds, the places in the table and the
/// absent players, later the lineups, the events and the statistics.
class MatchScreen extends ConsumerWidget {
  const MatchScreen({super.key, required this.fixtureId});

  final int fixtureId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final provider = matchDetailsProvider(fixtureId);
    final state = ref.watch(provider);
    final match = state.valueOrNull;

    return ContentWidth(
      child: Scaffold(
        appBar: AppBar(title: Text(match?.leagueName ?? loc.match_title)),
        body: state.isLoading && !state.hasValue
            ? const Center(child: CircularProgressIndicator())
            : state.hasError
            ? MessageView(
                text: loc.match_load_error,
                actionLabel: loc.common_retry,
                onAction: () => ref.invalidate(provider),
              )
            : match == null
            ? MessageView(text: loc.match_not_found)
            : RefreshIndicator(
                onRefresh: () async {
                  try {
                    ref
                      ..invalidate(upcomingMatchesProvider)
                      ..invalidate(provider);
                    await ref.read(provider.future);
                  } catch (_) {
                    // The screen shows the failure from the provider's state.
                  }
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  children: [_Top(match), ...matchSections(loc, match)],
                ),
              ),
        bottomNavigationBar: const BetSlipBar(),
      ),
    );
  }
}

/// The match with its odds while it is on the match list, then with its score.
class _Top extends ConsumerWidget {
  const _Top(this.match);

  final MatchDetails match;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final upcoming = ref
        .watch(upcomingMatchesProvider)
        .valueOrNull
        ?.where((upcoming) => upcoming.id == match.fixtureId)
        .firstOrNull;
    if (upcoming != null) {
      return MatchCard(
        match: upcoming,
        now: ref.watch(clockProvider).valueOrNull ?? DateTime.now(),
        hasLink: false,
      );
    }

    final MatchDetails(:score, :halftime, :phase) = match;
    final notes = [
      if (score != null && halftime != null)
        loc.match_halftime('${halftime.home}–${halftime.away}'),
      if (phase == MatchPhase.finishedLate) loc.match_regular_time,
    ];
    return MatchFrame(
      isLarge: true,
      caption: loc.dateTime(match.kickoffAt),
      status: switch (phase) {
        MatchPhase.scheduled => null,
        MatchPhase.finished ||
        MatchPhase.finishedLate => loc.match_status_finished,
        MatchPhase.postponed => loc.match_status_postponed,
        MatchPhase.cancelled => loc.match_status_cancelled,
        MatchPhase.underWay => loc.match_status_under_way,
      },
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      center: score == null ? '–' : '${score.home}–${score.away}',
      child: notes.isEmpty
          ? const SizedBox.shrink()
          : Text(
              notes.join('\n'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
    );
  }
}
