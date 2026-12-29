import 'package:flutter/material.dart';

/// Lets a drawing jump to its place when it comes on screen, and again when the
/// user comes back to its page. With animations switched off it is just there.
class PopIn extends StatefulWidget {
  const PopIn({
    super.key,
    this.delay = Duration.zero,
    this.from = Offset.zero,
    required this.child,
  });

  final Duration delay;

  /// Where it comes from, in its own size. Without one it grows.
  final Offset from;
  final Widget child;

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 450);

  late final _controller = AnimationController(
    vsync: this,
    duration: widget.delay + _duration,
  );
  late final _progress = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delay.inMilliseconds / (widget.delay + _duration).inMilliseconds,
      1,
      curve: Curves.easeOutBack,
    ),
  );
  bool _isShown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A page of the menu stays alive behind the others, with its tickers off.
    final isShown = TickerMode.valuesOf(context).enabled;
    if (isShown == _isShown) return;
    _isShown = isShown;
    if (!isShown) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.from == Offset.zero
      ? ScaleTransition(scale: _progress, child: widget.child)
      : SlideTransition(
          position: Tween(
            begin: widget.from,
            end: Offset.zero,
          ).animate(_progress),
          child: widget.child,
        );
}
