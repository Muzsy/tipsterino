import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/changing_room/presentation/screens/changing_room_screen.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/play/play.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/app_logo.dart';
import 'package:tipsterino/src/shared/widgets/content_width.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';

import '../update/app_update_bar.dart';
import 'menu_pages.dart';
import 'one_line_labels.dart';

class AppShell extends ConsumerWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  /// From this window width the side menu has room for the name of the app.
  static const _wideMenuWidth = 1200.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = GoRouter.of(context);
    final loc = AppLocalizations.of(context)!;
    final tabs = _tabs(
      loc,
      news: ref.watch(newsProvider),
      hasPlayTab: ref.watch(playTabEnabledProvider),
      hasHub: ref.watch(playHubEnabledProvider),
    );
    final location = router.state.uri.path;

    final selectedIndex = tabs.indexWhere(
      (entry) => [entry.path, ...entry.subPaths].any(location.startsWith),
    );
    final currentIndex = selectedIndex == -1 ? 0 : selectedIndex;

    void open(int index) {
      final destination = tabs[index].path;
      if (router.state.uri.path != destination) {
        router.go(destination);
      }
    }

    final screen = ContentWidth(
      // The pages of the menu are beside each other, each with its own width.
      maxWidth: MenuPages.screens.containsKey(location)
          ? double.infinity
          : location == '/changing-room'
          ? ChangingRoomScreen.maxWidth
          : 760,
      // Messages appear on the screen itself, so they do not cover the buttons
      // at its bottom.
      child: ScaffoldMessenger(child: child),
    );
    final content = Column(
      children: [
        Expanded(child: screen),
        AppUpdateBar(location: location),
      ],
    );

    final width = MediaQuery.sizeOf(context).width;
    if (width >= MenuPages.sideMenuWidth) {
      final isWide = width >= _wideMenuWidth;
      final palette = AppSkin.of(context).palette;
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              SceneGround(
                colors: (ground: palette.bar, text: palette.onBar),
                child: NavigationRail(
                  backgroundColor: Colors.transparent,
                  extended: isWide,
                  scrollable: true,
                  labelType: isWide ? null : NavigationRailLabelType.all,
                  leading: Padding(
                    padding: EdgeInsets.all(isWide ? 16 : 8),
                    child: AppLogo(color: palette.onBar, isIconOnly: !isWide),
                  ),
                  selectedIndex: currentIndex,
                  onDestinationSelected: open,
                  destinations: [
                    for (final tab in tabs)
                      NavigationRailDestination(
                        icon: Badge(
                          isLabelVisible: tab.hasNews,
                          child: _spot(tab, Icon(tab.icon)),
                        ),
                        label: Text(tab.label),
                      ),
                  ],
                ),
              ),
              // The menu already has the colour of the title bar.
              Expanded(child: PlainAppBar(child: content)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(child: content),
      bottomNavigationBar: OneLineLabels(
        labels: [for (final tab in tabs) tab.label],
        child: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: open,
          destinations: [
            for (final tab in tabs)
              _spot(
                tab,
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: tab.hasNews,
                    child: Icon(tab.icon),
                  ),
                  label: tab.label,
                ),
              ),
          ],
        ),
      ),
    );
  }

  static Widget _spot(_ShellTab tab, Widget child) => switch (tab.path) {
    '/play' => GuideTarget(spot: GuideSpot.playTab, child: child),
    '/matches' => GuideTarget(spot: GuideSpot.matchesTab, child: child),
    _ => child,
  };

  static const _gamePaths = ['/challenges', '/team'];

  // Guests see the same menu; the router asks them to sign in for the profile.
  // The forum joins it once it is built.
  static List<_ShellTab> _tabs(
    AppLocalizations loc, {
    required News news,
    required bool hasPlayTab,
    required bool hasHub,
  }) => [
    _ShellTab(
      path: '/home',
      subPaths: [if (!hasHub) '/tasks'],
      icon: Icons.home,
      label: loc.homeTab,
    ),
    _ShellTab(
      path: '/matches',
      icon: Icons.sports_soccer,
      label: loc.matchesTab,
    ),
    _ShellTab(path: '/bets', icon: Icons.receipt_long, label: loc.betsTab),
    if (hasPlayTab)
      _ShellTab(
        path: '/play',
        subPaths: [
          ..._gamePaths,
          '/machine',
          '/cups',
          '/penalty',
          '/more-less',
          '/card-battle',
          '/football-quiz',
          '/leaderboard',
          if (hasHub) '/tasks',
        ],
        icon: Icons.sports_esports,
        label: loc.playTab,
        hasNews: news.hasGames,
      )
    else
      _ShellTab(
        path: '/leaderboard',
        icon: Icons.emoji_events,
        label: loc.leaderboardTab,
      ),
    _ShellTab(
      path: '/profile',
      subPaths: [
        '/settings',
        '/admin',
        '/events',
        '/transactions',
        '/friends',
        '/shop',
        '/changing-room',
        '/shirt',
        '/gifts',
        '/membership',
        '/invite-friends',
        '/users',
        '/chat',
        if (!hasPlayTab) ..._gamePaths,
      ],
      icon: Icons.person,
      label: loc.profileTab,
      hasNews: !hasHub && news.friends > 0 || (!hasPlayTab && news.hasGames),
    ),
  ];
}

class _ShellTab {
  final String path;

  /// Other screens that belong to this tab.
  final List<String> subPaths;
  final IconData icon;
  final String label;

  /// Whether something new waits on the screens of this tab. Only a dot, as
  /// the number is on the bell.
  final bool hasNews;
  const _ShellTab({
    required this.path,
    this.subPaths = const [],
    required this.icon,
    required this.label,
    this.hasNews = false,
  });
}
