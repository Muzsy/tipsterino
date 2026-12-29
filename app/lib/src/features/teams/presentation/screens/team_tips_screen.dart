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
import 'package:tipsterino/src/features/match_questions/presentation/widgets/match_questions_section.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_frame.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../../domain/team_match.dart';
import '../state/teams_providers.dart';
import '../team_labels.dart';

/// The matches of the week: tipping on them, then what everybody tipped.
class TeamTipsScreen extends ConsumerStatefulWidget {
  const TeamTipsScreen({super.key});

  @override
  ConsumerState<TeamTipsScreen> createState() => _TeamTipsScreenState();
}

class _TeamTipsScreenState extends ConsumerState<TeamTipsScreen> {
  /// Tips that are not sent yet.
  final ChallengeTips _changes = {};
  bool _isSending = false;

  Future<void> _submit(TeamMatch match, ChallengeTips tips) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isSending = true);
    String message;
    try {
      final reason = await ref
          .read(teamsRepositoryProvider)!
          .submitTips(match.roundId, tips);
      if (reason == null) _changes.clear();
      message = reason == null ? loc.challenges_saved : loc.teamRefusal(reason);
    } catch (error) {
      debugPrint('Sending the team tips failed: $error');
      message = loc.unknown_error_try_again;
    }
    if (!mounted) return;
    ref.invalidate(teamMatchProvider);
    setState(() => _isSending = false);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(teamMatchProvider);
    final match = state.valueOrNull;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(loc.teams_tips_title)),
      bottomNavigationBar: match != null && match.canTipAt(now)
          ? _actions(loc, match)
          : null,
      body: match != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  loc.teamStatus(match, now),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(loc.teams_rules),
                const SizedBox(height: 8),
                for (final fixture in match.fixtures)
                  _fixture(loc, match, fixture, now),
                MatchQuestionsSection(
                  questions: match.questions,
                  matches: match.fixtures.map((fixture) => fixture.match),
                  now: now,
                  isOpen: match.canTipAt(now),
                  onAnswered: () => ref.invalidate(teamMatchProvider),
                ),
                if (match.isOpenAt(now))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      loc.teams_tippers(match.tippers),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            )
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.hasError
          ? MessageView(
              text: loc.teams_load_error,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(teamMatchProvider),
            )
          : MessageView(text: loc.teams_no_match),
    );
  }

  Widget _actions(AppLocalizations loc, TeamMatch match) {
    final tips = {
      for (final TeamFixture(:match) in match.fixtures)
        match.fixtureId: ?_changes[match.fixtureId] ?? match.myOutcome,
    };
    final isComplete = tips.length == match.fixtures.length;
    return ChallengeActions(
      text: isComplete
          ? loc.challenges_deadline(loc.dateTime(match.closesAt))
          : loc.teams_tip_all(match.fixtures.length - tips.length),
      label: loc.challenges_save,
      onPressed: !_isSending && isComplete && _changes.isNotEmpty
          ? () => _submit(match, tips)
          : null,
    );
  }

  Widget _fixture(
    AppLocalizations loc,
    TeamMatch teamMatch,
    TeamFixture fixture,
    DateTime now,
  ) {
    final match = fixture.match;
    final ChallengeMatch(:homeGoals, :awayGoals, :myOutcome) = match;
    final tips = fixture.tips;
    return MatchFrame(
      linkedFixtureId: match.fixtureId,
      helpedFixtureId: teamMatch.isOpenAt(now) ? match.fixtureId : null,
      key: ValueKey(match.fixtureId),
      caption: match.leagueName,
      status: match.isVoid ? loc.tip_status_void : null,
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      center: homeGoals == null || awayGoals == null
          ? loc.time(match.kickoffAt)
          : '$homeGoals–$awayGoals',
      centerNote: loc.day(match.kickoffAt.toLocal()),
      child: teamMatch.isOpenAt(now)
          ? OutcomeButtons(
              odds: (outcome) => match.odds[outcome]!,
              selected: _changes[match.fixtureId] ?? myOutcome,
              onSelected: _isSending || !teamMatch.canTip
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
                _tip(
                  loc,
                  match,
                  loc.challenges_you,
                  myOutcome,
                  missingText: loc.challenges_no_tip,
                ),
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
    BetOutcome? outcome, {
    String missingText = '',
  }) => LabelValueRow(
    name,
    outcome == null
        ? missingText
        : match.isDecided
        ? loc.challenges_points(
            loc.outcome(outcome),
            loc.odds(match.pointsFor(outcome)),
          )
        : '${loc.outcome(outcome)} (${loc.odds(match.odds[outcome]!)})',
    isStrong: outcome != null && outcome == match.result,
  );
}
