import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/profile/presentation/level_reward_labels.dart';
import 'package:tipsterino/src/features/profile/presentation/state/level_looks_providers.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

import '../../domain/leaderboard.dart';
import '../leaderboard_labels.dart';

/// The first places of [leaderboard]: the winner in the middle, the second on
/// the left. Who shares a place stands on a step of the same height.
class Podium extends StatelessWidget {
  const Podium({super.key, required this.leaderboard});

  final Leaderboard leaderboard;

  static const places = 3;

  @override
  Widget build(BuildContext context) {
    final entries = leaderboard.entries;
    return ScenePanel(
      colors: AppSkin.of(context).style.machineScene,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final index in const [1, 0, 2])
                  Expanded(
                    child: index < entries.length
                        ? _Step(
                            leaderboard: leaderboard,
                            entry: entries[index],
                            index: index,
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Step extends ConsumerWidget {
  const _Step({
    required this.leaderboard,
    required this.entry,
    required this.index,
  });

  final Leaderboard leaderboard;
  final LeaderboardEntry entry;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final colors = AppSkin.of(context).style.machineScene;
    final textTheme = Theme.of(context).textTheme;
    final rank = entry.rank ?? index + 1;
    final (color, rise) = switch (rank) {
      1 => (SceneInk.gold, 36.0),
      2 => (SceneInk.silver, 16.0),
      _ => (SceneInk.bronze, 0.0),
    };
    final hitRate = loc.leaderboardHitRate(entry);
    final title = loc.lookTitle(
      ref.watch(lookProvider(entry.profile.id)).valueOrNull,
    );
    Text line(String text, TextStyle? style) => Text(
      text,
      textAlign: TextAlign.center,
      style: style?.copyWith(color: SceneInk.step),
    );
    return MergeSemantics(
      child: InkWell(
        onTap: leaderboard.me == null
            ? null
            : () => openLeaderboardProfile(context, leaderboard, entry),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopIn(
              delay: Duration(milliseconds: 100 * (Podium.places - index)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (rank == 1)
                    SvgPicture.asset(
                      'assets/reactions/crown.svg',
                      height: 34,
                      excludeFromSemantics: true,
                    ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: SceneInk.white,
                      shape: BoxShape.circle,
                    ),
                    child: ProfileAvatar(
                      profile: entry.profile,
                      radius: rank == 1 ? 38 : 30,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            // Hides the pattern behind the name.
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: colors.ground,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                children: [
                  Text(
                    leaderboard.isMe(entry)
                        ? loc.leaderboard_me(entry.profile.nickname)
                        : entry.profile.nickname,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textTheme.titleSmall,
                  ),
                  if (title != null)
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              color: color,
              // Below the texts, so big letters do not make the steps even.
              padding: EdgeInsets.fromLTRB(4, 6, 4, 6 + rise),
              child: Column(
                children: [
                  line('$rank', textTheme.headlineSmall),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: line(
                      loc.leaderboardScore(entry),
                      textTheme.titleMedium,
                    ),
                  ),
                  line(
                    loc.leaderboard_tickets(entry.tickets),
                    textTheme.bodySmall,
                  ),
                  if (hitRate != null) line(hitRate, textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
