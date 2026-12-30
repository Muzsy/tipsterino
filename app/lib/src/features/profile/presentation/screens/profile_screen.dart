import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/badges/presentation/state/badges_providers.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badges_card.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/first_players/first_players.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/friends_button.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/leaderboard_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/period_results_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/medals_card.dart';
import 'package:tipsterino/src/features/membership/membership.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/play/play.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/level_progress.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/features/wallet/wallet.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/app_sheet.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/menu_page.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

import '../../domain/user_profile.dart';
import '../state/level_looks_providers.dart';
import '../state/profile_providers.dart';
import '../widgets/avatar_picker.dart';
import '../widgets/look_editor.dart';
import '../widgets/profile_panel.dart';
import '../widgets/stats_card.dart';

/// The signed-in user's own profile.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(profileProvider(null));
    final profile = state.valueOrNull;
    final news = ref.watch(newsProvider);
    // The games are there then.
    final hasPlayTab = ref.watch(playTabEnabledProvider);
    // The tasks are on the Play tab and the friends on the title bar then.
    final hasHub = ref.watch(playHubEnabledProvider);

    return RefreshOnReturn(
      onReturn: () => ref
        ..invalidate(profileProvider(null))
        ..invalidate(walletBalanceProvider)
        ..invalidate(badgesProvider(null))
        ..invalidate(medalsProvider(null))
        ..invalidate(cupWinsProvider(null))
        ..invalidate(clubMonthsProvider)
        ..invalidate(isFirstPlayerProvider)
        ..invalidate(levelRewardsProvider)
        ..invalidate(taskBoardProvider)
        ..invalidate(shopProvider)
        ..invalidate(myShirtProvider)
        ..invalidate(myGiftsProvider)
        ..invalidate(membershipProvider),
      child: Scaffold(
        appBar: AppBar(
          title: Text(loc.profileTab),
          actions: [
            const FriendsButton(),
            const NotificationsBell(),
            IconButton(
              icon: const Icon(Icons.settings),
              tooltip: loc.settingsTab,
              onPressed: () => context.pushNamed('settings'),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () => Future.wait([
            ref.refresh(profileProvider(null).future),
            ref.refresh(walletBalanceProvider.future),
            ref.refresh(badgesProvider(null).future),
            ref.refresh(taskBoardProvider.future),
            ref.refresh(shopProvider.future),
            ref.refresh(myShirtProvider.future),
            ref.refresh(myGiftsProvider.future),
          ]),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (profile != null) ...[
                _Header(profile: profile),
                const SizedBox(height: 16),
              ] else if (state.isLoading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.hasError)
                LoadErrorCard(
                  text: loc.profile_load_error,
                  onRetry: () => ref.invalidate(profileProvider(null)),
                ),
              const _CoinsAndShop(),
              if (profile != null) StatsCard(profile: profile),
              const MedalsCard(),
              const CupWinsCard(),
              if (profile != null)
                FirstPlayerCard(userId: profile.profile.id, isOwn: true),
              const BadgesCard(),
              if (!hasHub)
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const Icon(Icons.task_alt),
                    title: Text(loc.tasks_title),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.pushNamed('tasks'),
                  ),
                ),
              if (!hasPlayTab)
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: NewsBadge(
                      count: news.challengeIds.length,
                      child: const Icon(Icons.sports_score),
                    ),
                    title: Text(loc.challenges_title),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.pushNamed('challenges'),
                  ),
                ),
              if (!hasPlayTab && ref.watch(teamsEnabledProvider))
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: NewsBadge(
                      count: news.team,
                      child: const Icon(Icons.groups),
                    ),
                    title: Text(loc.teams_title),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.pushNamed('team'),
                  ),
                ),
              if (!hasHub)
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: NewsBadge(
                      count: news.friends,
                      child: const Icon(Icons.group_outlined),
                    ),
                    title: Text(loc.friends_title),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.pushNamed('friends'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The way to the TippCoins and to the shop.
class _CoinsAndShop extends ConsumerWidget {
  const _CoinsAndShop();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final style = AppSkin.of(context).style;
    final balance = ref.watch(walletBalanceProvider);
    final coins = balance.valueOrNull;
    final hasFailed = balance.hasError && !balance.isLoading;
    final shop = ref.watch(shopProvider).valueOrNull;
    Widget art(String name) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SvgPicture.asset('assets/play/$name.svg', height: 74),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tells about the failure.
        if (hasFailed) const BalanceCard(),
        CardGrid(
          columns: 2,
          fillsLastRow: true,
          children: [
            if (!hasFailed && (coins != null || balance.isLoading))
              SceneTile(
                colors: style.cupScene,
                art: art('coins'),
                title: coins == null ? '…' : loc.coins(coins),
                subtitle: loc.wallet_balance_label,
                onTap: () => context.pushNamed('transactions'),
              ),
            if (ref.watch(shopEnabledProvider))
              SceneTile(
                colors: style.machineScene,
                art: art('shop'),
                title: loc.shop_title,
                subtitle: shop == null ? null : loc.shop_points(shop.balance),
                onTap: () => context.pushNamed('shop'),
              ),
          ],
        ),
      ],
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.profile});

  final UserProfile profile;

  Future<void> _changeAvatar(BuildContext context, WidgetRef ref) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context);
    final key = await showAvatarPicker(
      context,
      nickname: profile.profile.nickname,
      selected: profile.profile.avatarKey,
      gifts: [
        for (final gift
            in ref.read(myGiftsProvider).valueOrNull?.gifts ??
                const <MonthlyGift>[])
          if (gift.isOwned && gift.gift.kind == GiftKind.avatar) gift.gift.code,
      ],
    );
    if (key == null || key == profile.profile.avatarKey || !context.mounted) {
      return;
    }
    try {
      await ref.read(profileRepositoryProvider)!.setAvatar(key);
      // Through the container: the user may have opened another screen by now,
      // which then shows the avatar from before.
      container
        ..invalidate(profileProvider)
        ..invalidate(myGiftsProvider)
        ..invalidate(leaderboardProvider);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(loc.profile_avatar_error)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final email = ref.watch(
      authNotifierProvider.select((state) => state.session?.user.email),
    );
    final rewards = ref.watch(levelRewardsProvider).valueOrNull;
    final myShirt = ref.watch(myShirtProvider).valueOrNull;
    final hasGifts = ref.watch(myGiftsProvider).valueOrNull != null;
    // What of the look can be changed, in the order of the sheet.
    final changes = <({IconData icon, String label, VoidCallback open})>[
      (
        icon: Icons.face,
        label: loc.look_avatar,
        open: () => _changeAvatar(context, ref),
      ),
      if (rewards != null && rewards.level > 1)
        (
          icon: Icons.workspace_premium_outlined,
          label: loc.look_change,
          open: () => showLookEditor(
            context,
            profile: profile.profile,
            rewards: rewards,
          ),
        ),
      // Without the right to design, only to take it off or to become a member.
      if (myShirt != null &&
          (myShirt.canDesign ||
              myShirt.shirt != null ||
              ref.watch(canJoinProvider)))
        (
          icon: Icons.checkroom,
          label: myShirt.shirt == null ? loc.shirt_design : loc.shirt_change,
          open: () => context.pushNamed('shirt'),
        ),
      if (hasGifts)
        (
          icon: Icons.card_giftcard,
          label: loc.gifts_title,
          open: () => context.pushNamed('gifts'),
        ),
    ];

    Future<void> changeLook() async {
      if (changes case [final only]) return only.open();
      final open = await showAppSheet<VoidCallback>(
        context,
        title: loc.look_edit,
        builder: (context) => ListView(
          shrinkWrap: true,
          children: [
            for (final change in changes)
              ListTile(
                leading: Icon(change.icon),
                title: Text(change.label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).pop(change.open),
              ),
          ],
        ),
      );
      if (context.mounted) open?.call();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfilePanel(profile: profile, email: email),
        // Empty until the XP is known.
        if (ref.watch(taskBoardProvider).valueOrNull != null)
          const Card(
            margin: EdgeInsets.only(top: 8),
            child: Padding(padding: EdgeInsets.all(16), child: LevelProgress()),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: changeLook,
          icon: const Icon(Icons.brush),
          label: Text(loc.look_edit),
        ),
        if (profile.isPrivate)
          Center(
            child: Chip(
              avatar: const Icon(Icons.lock_outline, size: 18),
              label: Text(loc.settings_private_profile),
            ),
          ),
      ],
    );
  }
}
