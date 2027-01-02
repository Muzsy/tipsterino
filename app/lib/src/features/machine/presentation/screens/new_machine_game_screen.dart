import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/challenges/presentation/widgets/tip_chooser.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';
import 'package:tipsterino/src/features/membership/membership.dart';

import '../../domain/machine_round.dart';
import '../machine_labels.dart';
import '../state/machine_providers.dart';

/// A new game against the machine, on matches of the user's choice.
class NewMachineGameScreen extends ConsumerStatefulWidget {
  const NewMachineGameScreen({
    super.key,
    this.fromSlip = false,
    this.fromTicketId,
  });

  /// Whether it starts with the tips of the bet slip. The slip itself stays.
  final bool fromSlip;

  /// Optional submitted ticket id whose still-open tips are prefilled.
  final String? fromTicketId;

  @override
  ConsumerState<NewMachineGameScreen> createState() =>
      _NewMachineGameScreenState();
}

class _NewMachineGameScreenState extends ConsumerState<NewMachineGameScreen> {
  /// The same for every try, so a lost answer cannot start two games.
  final _requestId = newRequestId();

  void _show(String message) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _send(ChallengeTips tips) async {
    final loc = AppLocalizations.of(context)!;
    MachineGameAnswer? answer;
    try {
      answer = await ref
          .read(machineRepositoryProvider)
          ?.startGame(requestId: _requestId, tips: tips);
    } catch (error) {
      debugPrint('Starting a game against the machine failed: $error');
    }
    if (!mounted) return;
    switch (answer) {
      case MachineGameStarted(:final game):
        ref.invalidate(machineGamesProvider);
        // Back leads to the machine, not to a second game.
        context.goNamed('machineGame', pathParameters: {'gameId': game.id});
      case final MachineGameRefused refusal:
        if (refusal.reason == 'matches_unavailable') {
          ref.invalidate(upcomingMatchesProvider);
        }
        _show(loc.machineRefusal(refusal));
      case null:
        _show(loc.challenges_error_generic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isEnabled = ref.watch(machineGamesEnabledProvider);
    final canStart = ref.watch(canStartMachineGameProvider);
    if (isEnabled && !canStart) {
      return Scaffold(
        appBar: AppBar(title: Text(loc.machine_title)),
        body: ref.watch(canJoinProvider)
            ? MessageView(
                text: loc.machine_games_used,
                actionLabel: loc.membership_open,
                onAction: () => context.pushNamed('membership'),
              )
            : MessageView(text: loc.machine_games_used),
      );
    }
    final xp = ref
        .watch(appSettingsProvider)
        .valueOrNull?['machine_game_win_xp'];
    return TipChooser(
      title: loc.machine_title,
      intro: (min, max) => min == null || max == null
          ? loc.machine_choose_any
          : loc.machine_choose(min, max),
      rules: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          [
            loc.machine_rules,
            if (xp != null && xp > 0) loc.machine_game_rules_win(xp),
          ].join(' '),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
      sendLabel: loc.machine_start,
      onSend: _send,
      fromSlip: widget.fromSlip,
      fromTicketId: widget.fromTicketId,
    );
  }
}
