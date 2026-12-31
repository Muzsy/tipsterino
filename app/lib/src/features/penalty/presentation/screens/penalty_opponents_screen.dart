import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/player_name.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/penalty_duel.dart';
import '../start_penalty.dart';
import '../state/penalty_providers.dart';
import '../widgets/penalty_figure.dart';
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
      body: RefreshIndicator(
        onRefresh: () => ref
            .refresh(penaltyOpponentsProvider.future)
            .then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const PenaltyPoster(),
            SectionTitle(loc.penalty_opponents),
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
            else ...[
              _Opponent(
                profile: null,
                name: loc.penalty_machine,
                status: opponents.machineLeft > 0
                    ? loc.penalty_machine_ready
                    : loc.penalty_machine_used,
                action: loc.penalty_play,
                onTap: _isStarting || opponents.machineLeft == 0
                    ? null
                    : () => _start(null),
              ),
              for (final friend in opponents.friends)
                _Opponent(
                  key: ValueKey(friend.profile.id),
                  profile: friend.profile,
                  name: friend.profile.nickname,
                  isHere: friend.isHere,
                  status: friend.isHere
                      ? loc.penalty_is_here
                      : loc.penalty_is_away,
                  action: friend.isHere ? loc.penalty_live : loc.penalty_send,
                  onTap: _isStarting ? null : () => _start(friend),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  opponents.friends.isEmpty
                      ? loc.penalty_no_friends
                      : loc.penalty_away_hint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (opponents.friends.isEmpty)
                OutlinedButton(
                  onPressed: () => context.pushNamed('friends'),
                  child: Text(loc.penalty_add_friend),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Opponent extends StatelessWidget {
  const _Opponent({
    super.key,
    required this.profile,
    required this.name,
    required this.status,
    required this.action,
    required this.onTap,
    this.isHere,
  });

  /// Null for the machine.
  final FriendProfile? profile;
  final String name;
  final String status;
  final String action;

  /// Null while nothing can be started.
  final VoidCallback? onTap;

  /// Null for the machine, which is always here.
  final bool? isHere;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    final textTheme = Theme.of(context).textTheme;
    final isHere = this.isHere;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            spacing: 12,
            children: [
              PenaltyFace(profile: profile, size: 52),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PlayerName(name, style: textTheme.titleMedium),
                    Row(
                      spacing: 6,
                      children: [
                        if (isHere != null)
                          Icon(
                            isHere ? Icons.circle : Icons.circle_outlined,
                            size: 12,
                            color: isHere ? palette.success : palette.muted,
                          ),
                        Flexible(
                          child: Text(status, style: textTheme.bodySmall),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              FilledButton(onPressed: onTap, child: Text(action)),
            ],
          ),
        ),
      ),
    );
  }
}
