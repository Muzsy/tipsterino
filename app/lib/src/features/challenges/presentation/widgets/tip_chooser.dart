import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/domain/ticket.dart';
import 'package:tipsterino/src/features/bets/presentation/state/tickets_providers.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/state/leagues_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_frame.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/challenge.dart';
import 'challenge_actions.dart';

/// Choosing matches with the user's own tips, for a new game without a stake.
class TipChooser extends ConsumerStatefulWidget {
  const TipChooser({
    super.key,
    required this.title,
    required this.intro,
    required this.rules,
    required this.sendLabel,
    required this.onSend,
    this.fromSlip = false,
    this.fromTicketId,
  });

  final String title;

  /// What to do. The limits are null while they are unknown.
  final String Function(int? min, int? max) intro;
  final Widget rules;
  final String sendLabel;

  /// Sends the tips, opens what was created or tells what went wrong.
  final Future<void> Function(ChallengeTips tips) onSend;

  /// Whether it starts with the tips of the bet slip. The slip itself stays.
  final bool fromSlip;

  /// Optional submitted ticket id whose still-open tips are prefilled.
  final String? fromTicketId;

  @override
  ConsumerState<TipChooser> createState() => _TipChooserState();
}

class _TipChooserState extends ConsumerState<TipChooser> {
  final ChallengeTips _tips = {};
  bool _isSending = false;
  ChallengeTips? _pendingSourceTips;
  late bool _prefilled = !widget.fromSlip && widget.fromTicketId == null;
  int? _trimmedMax;

  @override
  void initState() {
    super.initState();
    var isInitializing = true;
    if (widget.fromTicketId case final ticketId?) {
      ref.listenManual(ticketProvider(ticketId), (_, state) {
        if (_prefilled) return;
        final ticket = state.valueOrNull;
        if (ticket == null) return;
        _pendingSourceTips = {
          for (final tip in ticket.tips)
            if (tip.status == TipStatus.open && tip.outcome != null)
              tip.fixtureId: tip.outcome!,
        };
        if (!isInitializing && mounted) setState(() {});
      }, fireImmediately: true);
    } else if (widget.fromSlip) {
      // After reloading the page the saved slip arrives later.
      ref.listenManual(betSlipProvider, (_, slip) {
        if (_prefilled || slip.picks.isEmpty) return;
        _pendingSourceTips = {
          for (final pick in slip.picks.values) pick.fixtureId: pick.outcome,
        };
        if (!isInitializing && mounted) setState(() {});
      }, fireImmediately: true);
    }
    isInitializing = false;
  }

  void _show(String message) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _send(ChallengeTips tips) async {
    setState(() => _isSending = true);
    await widget.onSend(tips);
    if (mounted) setState(() => _isSending = false);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final settingsState = ref.watch(appSettingsProvider);
    final settings = settingsState.valueOrNull;
    // Null while unknown; the server checks the limits again.
    final min = settings?['challenge_min_matches'];
    final max = settings?['challenge_max_matches'];
    final split = ref.watch(leagueSplitProvider);
    final state = ref.watch(upcomingMatchesProvider);
    final matches =
        state.valueOrNull
            ?.where(
              (match) => match.availabilityAt(now) == MatchAvailability.open,
            )
            .toList()
          ?..sort((a, b) => a.kickoffAt.compareTo(b.kickoffAt));

    if (!_prefilled &&
        _pendingSourceTips != null &&
        matches != null &&
        !settingsState.isLoading) {
      _prefilled = true;
      final openSourceMatches = [
        for (final match in matches)
          if (_pendingSourceTips!.containsKey(match.id)) match,
      ];
      final toTake = max != null && openSourceMatches.length > max
          ? openSourceMatches.take(max)
          : openSourceMatches;
      for (final match in toTake) {
        _tips[match.id] = _pendingSourceTips![match.id]!;
      }
      if (max != null && openSourceMatches.length > max) {
        _trimmedMax = max;
      }
    }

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
      helpedFixtureId: match.id,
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
                _prefilled = true;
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
      appBar: AppBar(title: Text(widget.title)),
      bottomNavigationBar: matches == null || matches.isEmpty
          ? null
          : ChallengeActions(
              text: loc.challenges_chosen(tips.length),
              label: widget.sendLabel,
              onPressed: _isSending || tips.length < (min ?? 1)
                  ? null
                  : () => _send(tips),
            ),
      body: matches == null || split == null
          ? state.isLoading || split == null
                ? const Center(child: CircularProgressIndicator())
                : MessageView.error(
                    text: loc.matches_load_error,
                    onRetry: () => ref.invalidate(upcomingMatchesProvider),
                  )
          : matches.isEmpty
          ? MessageView(text: loc.matches_empty)
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  widget.intro(min, max),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (_trimmedMax case final trimmedMax?) ...[
                  const SizedBox(height: 4),
                  Text(
                    loc.tip_chooser_prefill_trimmed(trimmedMax),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                widget.rules,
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
