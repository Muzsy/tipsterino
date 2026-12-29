import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/label_value_row.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/challenges/presentation/widgets/challenge_actions.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_frame.dart';
import 'package:tipsterino/src/features/teams/domain/team_match.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../../domain/cup.dart';
import '../cup_labels.dart';
import '../state/cups_providers.dart';

/// The matches of a round: tipping on them, then what everybody tipped.
class CupRoundScreen extends ConsumerStatefulWidget {
  const CupRoundScreen({super.key, required this.cupId, required this.roundId});

  final String cupId;
  final String roundId;

  @override
  ConsumerState<CupRoundScreen> createState() => _CupRoundScreenState();
}

class _CupRoundScreenState extends ConsumerState<CupRoundScreen> {
  /// Tips that are not sent yet.
  final ChallengeTips _changes = {};
  bool _isSending = false;

  Future<void> _submit(ChallengeTips tips) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isSending = true);
    String message;
    try {
      final answer = await ref
          .read(cupsRepositoryProvider)!
          .submitTips(widget.roundId, tips);
      if (answer == 'saved') _changes.clear();
      message = switch (answer) {
        'saved' => loc.challenges_saved,
        'closed' => loc.teams_error_closed,
        _ => loc.cupRefusal(answer),
      };
    } catch (error) {
      debugPrint('Sending the cup tips failed: $error');
      message = loc.unknown_error_try_again;
    }
    if (!mounted) return;
    ref
      ..invalidate(cupRoundProvider(widget.roundId))
      ..invalidate(cupsProvider);
    setState(() => _isSending = false);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final provider = cupRoundProvider(widget.roundId);
    final state = ref.watch(provider);
    final round = state.valueOrNull;
    final cup = ref
        .watch(cupsProvider)
        .valueOrNull
        ?.where((cup) => cup.id == widget.cupId)
        .firstOrNull;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final isOpen = round != null && round.isOpenAt(now);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          cup == null || round == null
              ? loc.cups_one
              : '${cup.name}, ${loc.cupRound(cup, round.number)}',
        ),
      ),
      bottomNavigationBar: isOpen ? _actions(loc, round) : null,
      body: round != null
          ? RefreshIndicator(
              onRefresh: () =>
                  ref.refresh(provider.future).then((_) {}, onError: (_) {}),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (isOpen) Text(loc.teams_rules),
                  const SizedBox(height: 8),
                  for (final fixture in round.fixtures)
                    _fixture(loc, fixture, isOpen: isOpen),
                  if (isOpen)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        loc.cups_tippers(round.tippers),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            )
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.hasError
          ? MessageView(
              text: loc.cups_load_error,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(provider),
            )
          : MessageView(text: loc.cups_not_found),
    );
  }

  Widget _actions(AppLocalizations loc, CupRoundTips round) {
    final tips = {
      for (final TeamFixture(:match) in round.fixtures)
        match.fixtureId: ?_changes[match.fixtureId] ?? match.myOutcome,
    };
    final missing = round.fixtures.length - tips.length;
    return ChallengeActions(
      text: missing == 0
          ? loc.challenges_deadline(loc.dateTime(round.closesAt))
          : loc.teams_tip_all(missing),
      label: loc.challenges_save,
      onPressed: !_isSending && missing == 0 && _changes.isNotEmpty
          ? () => _submit(tips)
          : null,
    );
  }

  Widget _fixture(
    AppLocalizations loc,
    TeamFixture fixture, {
    required bool isOpen,
  }) {
    final TeamFixture(:match, :tips) = fixture;
    final ChallengeMatch(:homeGoals, :awayGoals, :myOutcome) = match;
    return MatchFrame(
      linkedFixtureId: match.fixtureId,
      helpedFixtureId: isOpen ? match.fixtureId : null,
      key: ValueKey(match.fixtureId),
      caption: match.leagueName,
      status: match.isVoid ? loc.tip_status_void : null,
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      center: homeGoals == null || awayGoals == null
          ? loc.time(match.kickoffAt)
          : '$homeGoals–$awayGoals',
      centerNote: loc.day(match.kickoffAt.toLocal()),
      child: isOpen
          ? OutcomeButtons(
              odds: (outcome) => match.odds[outcome]!,
              selected: _changes[match.fixtureId] ?? myOutcome,
              onSelected: _isSending
                  ? null
                  : (outcome) => setState(() {
                      if (outcome == myOutcome) {
                        _changes.remove(match.fixtureId);
                      } else {
                        _changes[match.fixtureId] = outcome;
                      }
                    }),
            )
          : Column(
              children: [
                _tip(loc, match, loc.challenges_you, myOutcome),
                if (tips == null)
                  LabelValueRow(loc.teams_others, loc.challenges_hidden)
                else
                  for (final (:nickname, :outcome) in tips)
                    _tip(
                      loc,
                      match,
                      nickname ?? loc.teams_hidden_member,
                      outcome,
                    ),
              ],
            ),
    );
  }

  Widget _tip(
    AppLocalizations loc,
    ChallengeMatch match,
    String name,
    BetOutcome? outcome,
  ) => LabelValueRow(
    name,
    outcome == null
        ? loc.challenges_no_tip
        : match.isDecided
        ? loc.challenges_points(
            loc.outcome(outcome),
            loc.odds(match.pointsFor(outcome)),
          )
        : '${loc.outcome(outcome)} (${loc.odds(match.odds[outcome]!)})',
    isStrong: outcome != null && outcome == match.result,
  );
}
