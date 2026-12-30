import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/profile/presentation/level_reward_labels.dart';
import 'package:tipsterino/src/features/profile/presentation/state/level_looks_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/surprises/surprises.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/features/wallet/wallet.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/coin_icon.dart';

import '../state/home_highlights_providers.dart';
import 'highlight_tile.dart';

/// The picture of the look with the profile card of the user on it. The picture
/// stays free above the card, in a wide window beside it.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.isWide});

  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final look = AppSkin.of(context).look;
    return Stack(
      children: [
        Positioned.fill(
          child: SvgPicture.asset(
            isWide ? look.bannerAsset : look.headerAsset,
            fit: BoxFit.cover,
            alignment: isWide ? Alignment.center : Alignment.topCenter,
            excludeFromSemantics: true,
          ),
        ),
        Positioned.fill(child: BannerWordsLayer(isWide: isWide)),
        Padding(
          padding: EdgeInsets.fromLTRB(16, isWide ? 32 : 92, 16, 16),
          child: Align(
            alignment: isWide ? Alignment.centerLeft : Alignment.center,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: const _ProfileCard(),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A new balance means a new ticket, a payout or a bonus.
    ref.listen(walletBalanceProvider.select((it) => it.valueOrNull), (
      previous,
      next,
    ) {
      if (previous != null && next != null) {
        ref.invalidate(homeHighlightsProvider);
      }
    });
    // Without the facts the rest of the card is still useful.
    final highlights =
        ref.watch(homeHighlightsProvider).valueOrNull ?? const [];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          spacing: 12,
          children: [
            const Row(
              spacing: 8,
              children: [
                Expanded(child: _Who()),
                _Balance(),
              ],
            ),
            if (highlights.isNotEmpty)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    for (final highlight in highlights)
                      Expanded(child: HighlightTile(highlight)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Avatar, name and level.
class _Who extends ConsumerWidget {
  const _Who();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    final profile = ref.watch(profileProvider(null)).valueOrNull?.profile;
    // Keeps the height while loading.
    if (profile == null) return const SizedBox(height: 56);
    final board = ref.watch(taskBoardProvider).valueOrNull;
    final title = loc.lookTitle(
      ref.watch(lookProvider(profile.id)).valueOrNull,
    );
    return InkWell(
      onTap: () => context.go('/profile'),
      borderRadius: skin.controlRadius,
      child: Row(
        spacing: 12,
        children: [
          ProfileAvatar(profile: profile, radius: 28),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                if (board != null) ...[
                  Text(
                    [loc.tasks_level(board.level), ?title].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: board.levelProgress,
                    minHeight: 6,
                    color: skin.palette.link,
                    backgroundColor: skin.palette.raised,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Balance extends ConsumerWidget {
  const _Balance();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final balance = ref.watch(walletBalanceProvider);
    final value = balance.valueOrNull;
    final hasError = balance.hasError && !balance.isLoading;
    return Semantics(
      button: true,
      label: value == null ? null : loc.coins(value),
      excludeSemantics: value != null,
      child: InkWell(
        onTap: hasError
            ? () => ref.invalidate(walletBalanceProvider)
            : () => context.pushNamed('transactions'),
        borderRadius: AppSkin.of(context).controlRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              const CoinIcon(size: 24),
              if (hasError)
                Icon(Icons.refresh, semanticLabel: loc.wallet_retry)
              else
                Text(
                  value == null ? '…' : loc.number(value),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
