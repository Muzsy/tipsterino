import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:tipsterino/l10n/app_localizations.dart';

class AppShell extends StatelessWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);
    final loc = AppLocalizations.of(context)!;
    final tabs = _tabs(loc);
    final location = router.state.uri.path;

    final selectedIndex = tabs.indexWhere(
      (entry) => [entry.path, ...entry.subPaths].any(location.startsWith),
    );
    final currentIndex = selectedIndex == -1 ? 0 : selectedIndex;

    return Scaffold(
      body: SafeArea(child: child),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: currentIndex,
        onTap: (index) {
          final destination = tabs[index].path;
          if (router.state.uri.path != destination) {
            router.go(destination);
          }
        },
        items: tabs
            .map(
              (tab) => BottomNavigationBarItem(
                icon: Icon(tab.icon),
                label: tab.label,
              ),
            )
            .toList(),
      ),
    );
  }

  // Guests see the same menu; the router asks them to sign in for the profile.
  // The forum joins it once it is built.
  static List<_ShellTab> _tabs(AppLocalizations loc) => [
    _ShellTab(path: '/home', icon: Icons.home, label: loc.homeTab),
    _ShellTab(
      path: '/matches',
      icon: Icons.sports_soccer,
      label: loc.matchesTab,
    ),
    _ShellTab(path: '/bets', icon: Icons.receipt_long, label: loc.betsTab),
    _ShellTab(
      path: '/profile',
      subPaths: ['/settings', '/events', '/transactions'],
      icon: Icons.person,
      label: loc.profileTab,
    ),
  ];
}

class _ShellTab {
  final String path;

  /// Other screens that belong to this tab.
  final List<String> subPaths;
  final IconData icon;
  final String label;
  const _ShellTab({
    required this.path,
    this.subPaths = const [],
    required this.icon,
    required this.label,
  });
}
