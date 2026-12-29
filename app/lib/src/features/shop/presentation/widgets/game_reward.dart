import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/shop.dart';
import '../state/shop_providers.dart';
import 'high_five_icon.dart';

/// What a finished game brought for the shop, and the way there. Nothing for a
/// game without points. Stands in a hero box.
class GameReward extends ConsumerWidget {
  const GameReward({super.key, required this.game, required this.id});

  final RewardedGame game;

  /// Of the round for a team match.
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points =
        ref.watch(shopRewardProvider((game: game, id: id))).valueOrNull ?? 0;
    if (points == 0) return const SizedBox.shrink();
    final color = DefaultTextStyle.of(context).style.color;
    return TextButton.icon(
      style: TextButton.styleFrom(foregroundColor: color, iconColor: color),
      onPressed: () => context.pushNamed('shop'),
      icon: const HighFiveIcon(),
      label: Text('+${AppLocalizations.of(context)!.shop_points(points)}'),
    );
  }
}
