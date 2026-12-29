import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/result_colors.dart';

import '../../domain/team_match.dart';

/// Everybody of the team beside each other: who has tipped, and after the
/// kickoff what they brought.
class TeamSquad extends ConsumerWidget {
  const TeamSquad({super.key, required this.match, required this.now});

  final TeamMatch match;
  final DateTime now;

  static const _maxColumns = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = [for (final player in match.players) ?player.profile?.id];
    final hasShirts = ids.any(
      (id) => ref.watch(shirtProvider(id)).valueOrNull != null,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // A shirt beside the avatar needs more room, so does big text.
            final columns =
                (constraints.maxWidth /
                        MediaQuery.textScalerOf(
                          context,
                        ).scale(hasShirts ? 100 : 78))
                    .floor()
                    .clamp(2, _maxColumns);
            return Wrap(
              alignment: WrapAlignment.center,
              runSpacing: 12,
              children: [
                for (final player in match.players)
                  SizedBox(
                    width: constraints.maxWidth / columns,
                    child: _Player(
                      player: player,
                      listedIds: ids,
                      isOpen: match.isOpenAt(now),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Player extends StatelessWidget {
  const _Player({
    required this.player,
    required this.listedIds,
    required this.isOpen,
  });

  final TeamPlayer player;
  final List<String> listedIds;
  final bool isOpen;

  /// Takes the colour out of who has not tipped.
  static const _grey = ColorFilter.matrix([
    ...[0.21, 0.72, 0.07, 0, 0],
    ...[0.21, 0.72, 0.07, 0, 0],
    ...[0.21, 0.72, 0.07, 0, 0],
    ...[0, 0, 0, 0.55, 0],
  ]);

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final picture = PlayerPicture(
      profile: player.profile,
      listedIds: listedIds,
      radius: 28,
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                if (player.hasTipped)
                  picture
                else
                  ColorFiltered(colorFilter: _grey, child: picture),
                if (player.hasTipped || isOpen)
                  Positioned(
                    right: -6,
                    top: -4,
                    child: _Mark(hasTipped: player.hasTipped),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              player.isMe
                  ? loc.challenges_you
                  : player.profile?.nickname ?? loc.teams_hidden_member,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.titleSmall,
            ),
            Text(
              player.hasTipped
                  ? isOpen
                        ? loc.teams_player_tipped
                        : loc.teams_player_hits(player.hits)
                  : isOpen
                  ? loc.teams_player_waiting
                  : loc.teams_player_out,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),
            if (player.hasTipped && !isOpen)
              Text(loc.odds(player.points), style: textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

/// The text below says the same.
class _Mark extends StatelessWidget {
  const _Mark({required this.hasTipped});

  final bool hasTipped;

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: hasTipped ? ResultColors.won : ResultColors.draw,
      border: Border.all(color: AppSkin.of(context).palette.card, width: 2),
    ),
    child: Icon(
      hasTipped ? Icons.check : Icons.schedule,
      size: 16,
      color: ResultColors.text,
    ),
  );
}
