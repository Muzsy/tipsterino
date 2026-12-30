import 'dart:async';

import 'package:flutter/material.dart';

/// A drawing that squashes when it is poked, and counts the pokes that follow
/// each other. Nothing gives away that it can be done.
class Pokeable extends StatefulWidget {
  const Pokeable({super.key, required this.onPoke, required this.child});

  /// The surprise comes at this one.
  static const pokes = 5;

  /// Null while there is nothing to find.
  final ValueChanged<int>? onPoke;
  final Widget child;

  @override
  State<Pokeable> createState() => _PokeableState();
}

class _PokeableState extends State<Pokeable>
    with SingleTickerProviderStateMixin {
  static const _patience = Duration(seconds: 3);

  late final AnimationController _controller;
  late final _width = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.14), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 1.14, end: 0.92), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.0), weight: 40),
  ]).animate(_controller);
  int _count = 0;
  Timer? _forget;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  void _poke() {
    _forget?.cancel();
    _forget = Timer(_patience, () => _count = 0);
    _count++;
    if (!MediaQuery.disableAnimationsOf(context)) _controller.forward(from: 0);
    final count = _count;
    if (count >= Pokeable.pokes) _count = 0;
    widget.onPoke!(count);
  }

  @override
  void dispose() {
    _forget?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onPoke == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: _poke,
      child: AnimatedBuilder(
        animation: _width,
        builder: (_, child) => Transform.scale(
          alignment: Alignment.bottomCenter,
          scaleX: _width.value,
          scaleY: 2 - _width.value,
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
