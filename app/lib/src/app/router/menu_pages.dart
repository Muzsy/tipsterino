import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/presentation/screens/bets_screen.dart';
import 'package:tipsterino/src/features/home/presentation/screens/home_screen.dart';
import 'package:tipsterino/src/features/matches/presentation/screens/matches_screen.dart';
import 'package:tipsterino/src/features/play/play.dart';
import 'package:tipsterino/src/features/profile/presentation/screens/profile_screen.dart';
import 'package:tipsterino/src/shared/widgets/content_width.dart';
import 'package:tipsterino/src/shared/widgets/menu_page.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';

/// The pages of the menu, beside each other. They stay alive, so changing them
/// builds nothing, and a finger can pull the next one in. Those not opened yet
/// are built one by one while the user does nothing.
class MenuPages extends ConsumerStatefulWidget {
  const MenuPages({super.key, required this.path, required this.opened});

  static const screens = <String, Widget>{
    '/home': HomeScreen(),
    '/matches': MatchesScreen(),
    '/bets': BetsScreen(),
    '/play': PlayScreen(),
    '/profile': ProfileScreen(),
  };

  /// From this window width the menu is at the side, and nothing is swiped.
  static const sideMenuWidth = 840.0;

  /// The page to show.
  final String path;

  /// The pages whose drawings already jumped to their places.
  final Set<String> opened;

  /// These screens put blocks beside each other.
  static double maxWidth(String path) =>
      const ['/home', '/matches'].contains(path) ? 1240 : 760;

  @override
  ConsumerState<MenuPages> createState() => _MenuPagesState();
}

class _MenuPagesState extends ConsumerState<MenuPages>
    with SingleTickerProviderStateMixin
    implements MenuSwipe {
  static const _settleTime = Duration(milliseconds: 250);

  /// Faster than this a short swipe is enough.
  static const _flingVelocity = 300.0;

  /// A finger that stops before it leaves has to pull in this much of the next
  /// page. Phones that stutter often report no speed.
  static const _enough = 0.3;

  /// Building a page holds everything up, so it waits for a quiet moment.
  static const _firstWait = Duration(milliseconds: 1500);
  static const _quietTime = Duration(milliseconds: 700);

  /// 0 is the first of [_paths], 1 the one beside it, and between them both are
  /// on the screen.
  late final _position = AnimationController.unbounded(vsync: this);

  /// The pages the user can go to.
  List<String> _paths = const [];
  late final _built = {widget.path};

  /// The page that stands still on the screen, or stood before the finger came.
  late String _current = widget.path;

  Timer? _prepareTimer;
  final _fingers = <int>{};

  int get _index => _paths.indexOf(widget.path);

  @override
  void initState() {
    super.initState();
    // Pages out of sight only read the clock, see [PageClock].
    ref.listenManual(clockProvider, (_, _) {});
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _prepareIn(_firstWait);
  }

  @override
  void didUpdateWidget(MenuPages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path == oldWidget.path) return;
    _built.add(widget.path);
    // After a swipe the page is already on its way.
    if (_position.isAnimating && _target == _index) return;
    _show();
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _prepareTimer?.cancel();
    _position.dispose();
    super.dispose();
  }

  void _show() {
    _current = widget.path;
    if (_index != -1) _position.value = _index.toDouble();
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent) {
      _fingers.add(event.pointer);
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _fingers.remove(event.pointer);
    } else if (event is! PointerScrollEvent) {
      return;
    }
    if (_prepareTimer != null) _prepareIn(_quietTime);
  }

  void _prepareIn(Duration wait) {
    _prepareTimer?.cancel();
    _prepareTimer = Timer(wait, _prepareNext);
  }

  void _prepareNext() {
    _prepareTimer = null;
    final missing = _paths.where((path) => !_built.contains(path)).toList();
    if (missing.isEmpty) return;
    if (_fingers.isEmpty && !_position.isAnimating) {
      int distance(String path) => (_paths.indexOf(path) - _index).abs();
      missing.sort((a, b) => distance(a) - distance(b));
      setState(() => _built.add(missing.first));
    }
    _prepareIn(_quietTime);
  }

  // The finger.

  int _target = 0;

  @override
  bool canMove(double dx) => dx < 0 ? _index < _paths.length - 1 : _index > 0;

  @override
  void move(double dx) {
    final width = context.size!.width;
    final index = _index;
    final position = (_position.value - dx / width)
        .clamp(index - 1, index + 1)
        .clamp(0, _paths.length - 1)
        .toDouble();
    final beside =
        _paths[position < index ? position.floor() : position.ceil()];
    if (!_built.contains(beside)) setState(() => _built.add(beside));
    _position.value = position;
  }

  @override
  void release(double velocity) {
    final position = _position.value;
    final moved = position - _index;
    _target = velocity.abs() < _flingVelocity
        ? _index + (moved.abs() < _enough ? 0 : moved.sign.toInt())
        : velocity < 0
        ? position.ceil()
        : position.floor();
    if (_target != _index) context.go(_paths[_target]);
    _position
        .animateTo(
          _target.toDouble(),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : _settleTime,
          curve: Curves.easeOutCubic,
        )
        .then((_) {
          if (mounted) setState(_show);
        });
  }

  @override
  Widget build(BuildContext context) {
    final isGuest =
        ref.watch(authNotifierProvider).status != AuthStatus.authenticated;
    final hasPlayTab = ref.watch(playTabEnabledProvider);
    final paths = [
      for (final path in MenuPages.screens.keys)
        if (path == widget.path ||
            !(isGuest && path == '/profile' || !hasPlayTab && path == '/play'))
          path,
    ];
    if (!listEquals(paths, _paths)) {
      _paths = paths;
      _show();
    }
    final canSwipe = MediaQuery.sizeOf(context).width < MenuPages.sideMenuWidth;
    final swipe = canSwipe ? this : null;
    return ClipRect(
      child: MenuSwipeArea(
        swipe: swipe,
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (final (index, path) in paths.indexed)
              if (_built.contains(path))
                _Slot(
                  key: ValueKey(path),
                  position: _position,
                  index: index,
                  isCurrent: path == _current,
                  swipe: swipe,
                  child: ContentWidth(
                    maxWidth: MenuPages.maxWidth(path),
                    child: PopInOnce(
                      name: path,
                      opened: widget.opened,
                      child: MenuPages.screens[path]!,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _Slot extends StatefulWidget {
  const _Slot({
    super.key,
    required this.position,
    required this.index,
    required this.isCurrent,
    required this.swipe,
    required this.child,
  });

  final Animation<double> position;
  final int index;
  final bool isCurrent;
  final MenuSwipe? swipe;
  final Widget child;

  @override
  State<_Slot> createState() => _SlotState();
}

class _SlotState extends State<_Slot> {
  // Each page scrolls on its own.
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.position,
    builder: (_, child) {
      final offset = widget.index - widget.position.value;
      final isVisible = offset.abs() < 1;
      return Offstage(
        offstage: !isVisible,
        child: TickerMode(
          enabled: isVisible,
          child: FractionalTranslation(
            translation: Offset(isVisible ? offset : 0, 0),
            child: child,
          ),
        ),
      );
    },
    child: RepaintBoundary(
      child: HeroMode(
        enabled: widget.isCurrent,
        child: ExcludeFocus(
          excluding: !widget.isCurrent,
          child: PrimaryScrollController(
            controller: _scroll,
            child: MenuPage(
              isCurrent: widget.isCurrent,
              swipe: widget.swipe,
              child: widget.child,
            ),
          ),
        ),
      ),
    ),
  );
}
