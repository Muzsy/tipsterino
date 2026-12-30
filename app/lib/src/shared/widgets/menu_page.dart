import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/time/clock_provider.dart';

/// Moves the pages of the menu under a finger.
abstract interface class MenuSwipe {
  /// Whether there is a page to come when the finger moves by [dx].
  bool canMove(double dx);
  void move(double dx);

  /// The finger left with this [velocity], in pixels per second.
  void release(double velocity);
}

/// A page of the menu. All of them stay alive beside each other, so a page that
/// is not [isCurrent] may be out of sight, or on its way in or out.
class MenuPage extends InheritedWidget {
  const MenuPage({
    super.key,
    required this.isCurrent,
    required this.swipe,
    required super.child,
  });

  final bool isCurrent;

  /// Null where the pages cannot be swiped, as beside the side menu.
  final MenuSwipe? swipe;

  static MenuPage? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MenuPage>();

  @override
  bool updateShouldNotify(MenuPage oldWidget) =>
      isCurrent != oldWidget.isCurrent || swipe != oldWidget.swipe;
}

extension PageClock on WidgetRef {
  /// The current time for what is on a page of the menu. While the page is out
  /// of sight nothing is built again at each tick, which would hold up the page
  /// on the screen.
  DateTime watchNow() {
    final isCurrent = MenuPage.maybeOf(context)?.isCurrent ?? true;
    final clock = isCurrent ? watch(clockProvider) : read(clockProvider);
    return clock.valueOrNull ?? DateTime.now();
  }
}

/// Calls [onReturn] when the user comes back to the page of the menu around it:
/// it stayed alive, so nothing else loads its data again.
class RefreshOnReturn extends StatefulWidget {
  const RefreshOnReturn({
    super.key,
    required this.onReturn,
    required this.child,
  });

  final VoidCallback onReturn;
  final Widget child;

  @override
  State<RefreshOnReturn> createState() => _RefreshOnReturnState();
}

class _RefreshOnReturnState extends State<RefreshOnReturn> {
  /// Going back and forth does not load everything each time.
  static const _freshFor = Duration(seconds: 10);

  Timer? _fresh;
  bool? _wasCurrent;

  void _startFresh() {
    _fresh?.cancel();
    _fresh = Timer(_freshFor, () {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isCurrent = MenuPage.maybeOf(context)?.isCurrent ?? true;
    final wasCurrent = _wasCurrent;
    _wasCurrent = isCurrent;
    if (wasCurrent == null) return _startFresh();
    if (!isCurrent || wasCurrent || _fresh!.isActive) return;
    _startFresh();
    // Nothing can change while the page is being built.
    scheduleMicrotask(() {
      if (mounted) widget.onReturn();
    });
  }

  @override
  void dispose() {
    _fresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Lets a finger on [child] move the pages of the menu. Whatever scrolls
/// sideways inside gets the finger first; around such a list, [canStart] says
/// in which directions the pages move instead of the list.
class MenuSwipeArea extends StatelessWidget {
  const MenuSwipeArea({
    super.key,
    this.swipe,
    this.canStart,
    required this.child,
  });

  /// The one of the [MenuPage] around it if null.
  final MenuSwipe? swipe;
  final bool Function(double dx)? canStart;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final swipe = this.swipe ?? MenuPage.maybeOf(context)?.swipe;
    final width = MediaQuery.sizeOf(context).width;
    return RawGestureDetector(
      excludeFromSemantics: true,
      gestures: {
        if (swipe != null)
          _MenuDragRecognizer:
              GestureRecognizerFactoryWithHandlers<_MenuDragRecognizer>(
                _MenuDragRecognizer.new,
                (recognizer) => recognizer
                  ..screenWidth = width
                  ..canStart = ((dx) =>
                      (canStart?.call(dx) ?? true) && swipe.canMove(dx))
                  ..onUpdate = ((details) => swipe.move(details.delta.dx))
                  ..onEnd = ((details) =>
                      swipe.release(details.velocity.pixelsPerSecond.dx)),
              ),
      },
      child: child,
    );
  }
}

class _MenuDragRecognizer extends HorizontalDragGestureRecognizer {
  // A mouse selects and a trackpad goes back in the browser.
  _MenuDragRecognizer()
    : super(
        supportedDevices: {PointerDeviceKind.touch, PointerDeviceKind.stylus},
      );

  /// Phones go back in the browser with a swipe from here.
  static const _edge = 24.0;

  double screenWidth = double.infinity;
  bool Function(double dx) canStart = (_) => true;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      event.position.dx >= _edge &&
      event.position.dx <= screenWidth - _edge &&
      super.isPointerAllowed(event);

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) =>
      super.hasSufficientGlobalDistanceToAccept(
        pointerDeviceKind,
        deviceTouchSlop,
      ) &&
      canStart(globalDistanceMoved);
}
