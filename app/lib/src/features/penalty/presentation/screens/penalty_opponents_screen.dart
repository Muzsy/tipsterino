import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/play/presentation/widgets/quick_game_opponents.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';

import '../../domain/penalty_duel.dart';
import '../start_penalty.dart';
import '../state/penalty_providers.dart';
import '../widgets/penalty_poster.dart';

/// Who to play a penalty duel against.
class PenaltyOpponentsScreen extends ConsumerStatefulWidget {
  const PenaltyOpponentsScreen({super.key});

  @override
  ConsumerState<PenaltyOpponentsScreen> createState() =>
      _PenaltyOpponentsScreenState();
}

class _PenaltyOpponentsScreenState
    extends ConsumerState<PenaltyOpponentsScreen> {
  bool _isStarting = false;

  Future<void> _start(PenaltyFriend? friend) async {
    if (friend != null && !friend.isHere) {
      context.pushNamed(
        'sendPenalty',
        pathParameters: {'friendId': friend.profile.id},
      );
      return;
    }
    setState(() => _isStarting = true);
    final duel = await startPenalty(context, ref, friend: friend?.profile);
    if (!mounted) return;
    setState(() => _isStarting = false);
    if (duel != null) {
      context.pushNamed('penaltyDuel', pathParameters: {'duelId': duel.id});
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(penaltyOpponentsProvider);
    final opponents = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(loc.penalty_title)),
      body: QuickGameSetup(
        onRefresh: () => ref
            .refresh(penaltyOpponentsProvider.future)
            .then((_) {}, onError: (_) {}),
        children: [
          const PenaltyPoster(),
          if (opponents == null)
            state.hasError && !state.isLoading
                ? LoadErrorCard(
                    onRetry: () => ref.invalidate(penaltyOpponentsProvider),
                  )
                : const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  )
          else
            QuickGameOpponents(
              friends: opponents.friends,
              hint: loc.penalty_away_hint,
              machineHint: opponents.machineLeft > 0
                  ? loc.penalty_machine_ready
                  : loc.penalty_machine_used,
              onPlayMachine: opponents.machineLeft > 0
                  ? () => _start(null)
                  : null,
              isStarting: _isStarting,
              friendAction: (friend) =>
                  friend.isHere ? loc.penalty_live : loc.penalty_send,
              onPlayFriends: (friends) => _start(friends.single),
            ),
        ],
      ),
    );
  }
}
