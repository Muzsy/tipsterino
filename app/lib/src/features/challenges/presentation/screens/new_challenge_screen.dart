import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/state/leagues_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_frame.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/challenge.dart';
import '../challenge_labels.dart';
import '../state/challenges_providers.dart';
import '../widgets/challenge_actions.dart';
import '../widgets/challenge_rules.dart';

/// Second step of a new challenge: the matches with the user's own tips.
class NewChallengeScreen extends ConsumerStatefulWidget {
  const NewChallengeScreen({
    super.key,
    required this.friendId,
    this.fromSlip = false,
  });

  final String friendId;

  /// Whether it starts with the tips of the bet slip. The slip itself stays.
  final bool fromSlip;

  @override
  ConsumerState<NewChallengeScreen> createState() => _NewChallengeScreenState();
}

class _NewChallengeScreenState extends ConsumerState<NewChallengeScreen> {
  /// The same for every try, so a lost answer cannot create two challenges.
  final _requestId = newRequestId();
  final ChallengeTips _tips = {};
  bool _isSending = false;
  late bool _waitsForSlip = widget.fromSlip;

  @override
  void initState() {
    super.initState();
    if (!widget.fromSlip) return;
    // After reloading the page the saved slip arrives later.
    ref.listenManual(betSlipProvider, (_, slip) {
      if (!_waitsForSlip || slip.picks.isEmpty) return;
      _waitsForSlip = false;
      for (final pick in slip.picks.values) {
        _tips[pick.fixtureId] = pick.outcome;
      }
      if (mounted) setState(() {});
    }, fireImmediately: true);
  }

  void _show(String message) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _send(ChallengeTips tips) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isSending = true);
    ChallengeAnswer? answer;
    try {
      answer = await ref
          .read(challengesRepositoryProvider)
          ?.create(
            requestId: _requestId,
            friendId: widget.friendId,
            tips: tips,
          );
    } catch (error) {
      debugPrint('Creating the challenge failed: $error');
    }
    if (!mounted) return;
    setState(() => _isSending = false);
    switch (answer) {
      case ChallengeSaved(:final challenge):
        ref.invalidate(challengesProvider);
        // Back leads to the list, not to a second challenge.
        context.goNamed(
          'challenge',
          pathParameters: {'challengeId': challenge.id},
        );
      case final ChallengeRefused refusal:
        if (refusal.reason == 'matches_unavailable') {
          ref.invalidate(upcomingMatchesProvider);
        }
        _show(loc.challengeRefusal(refusal));
      case null:
        _show(loc.challenges_error_generic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final settings = ref.watch(appSettingsProvider).valueOrNull;
    // Null while unknown; the server checks the limits again.
    final min = settings?['challenge_min_matches'];
    final max = settings?['challenge_max_matches'];
    final name =
        ref
            .watch(publicProfileProvider(widget.friendId))
            .valueOrNull
            ?.nickname ??
        loc.challenges_friend;
    final split = ref.watch(leagueSplitProvider);
    final state = ref.watch(upcomingMatchesProvider);
    final matches =
        state.valueOrNull
            ?.where(
              (match) => match.availabilityAt(now) == MatchAvailability.open,
            )
            .toList()
          ?..sort((a, b) => a.kickoffAt.compareTo(b.kickoffAt));
    // A match can close while the screen is open.
    final tips = {
      for (final match in matches ?? const <Match>[])
        match.id: ?_tips[match.id],
    };

    // The own leagues first, every part by kickoff.
    final (:own, :others, :extra) =
        split?.split(matches ?? const []) ??
        (own: const <Match>[], others: const <Match>[], extra: const <Match>[]);

    Widget card(Match match) => MatchFrame(
      key: ValueKey(match.id),
      caption: match.leagueName,
      center: loc.time(match.kickoffAt),
      centerNote: loc.day(match.kickoffAt.toLocal()),
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      child: OutcomeButtons(
        odds: match.odds!.of,
        selected: tips[match.id],
        onSelected: _isSending
            ? null
            : (outcome) {
                if (tips[match.id] == outcome) {
                  setState(() => _tips.remove(match.id));
                } else if (max != null &&
                    !tips.containsKey(match.id) &&
                    tips.length >= max) {
                  _show(loc.challenges_max(max));
                } else {
                  setState(() => _tips[match.id] = outcome);
                }
              },
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(loc.challenges_new)),
      bottomNavigationBar: matches == null || matches.isEmpty
          ? null
          : ChallengeActions(
              text: loc.challenges_chosen(tips.length),
              label: loc.challenges_send,
              onPressed: _isSending || tips.length < (min ?? 1)
                  ? null
                  : () => _send(tips),
            ),
      body: matches == null || split == null
          ? state.isLoading || split == null
                ? const Center(child: CircularProgressIndicator())
                : MessageView(
                    text: loc.matches_load_error,
                    actionLabel: loc.common_retry,
                    onAction: () => ref.invalidate(upcomingMatchesProvider),
                  )
          : matches.isEmpty
          ? MessageView(text: loc.matches_empty)
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  min == null || max == null
                      ? loc.challenges_choose_any(name)
                      : loc.challenges_choose(min, max, name),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const ChallengeRules(),
                for (final match in own) card(match),
                if (others.isNotEmpty) SectionTitle(loc.matches_other_leagues),
                for (final match in others) card(match),
                if (extra.isNotEmpty) SectionTitle(loc.matches_extra),
                for (final match in extra) card(match),
              ],
            ),
    );
  }
}
