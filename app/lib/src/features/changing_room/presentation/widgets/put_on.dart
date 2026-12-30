import 'package:flutter/material.dart';

/// Moves [child] when it is put on, which is whenever [worn] changes: it jumps a
/// little, or swings from its top. With animations switched off it stays still.
class PutOn extends StatefulWidget {
  const PutOn({
    super.key,
    required this.worn,
    this.swings = false,
    this.swingsAtFirst = false,
    required this.child,
  });

  final Object? worn;
  final bool swings;

  /// Also when it appears.
  final bool swingsAtFirst;
  final Widget child;

  @override
  State<PutOn> createState() => _PutOnState();
}

class _PutOnState extends State<PutOn> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.swings ? 900 : 380),
    value: 1,
  );

  /// Swings out less and less, and ends where it hangs.
  static final _angle = TweenSequence<double>([
    for (final (from, to, weight) in [
      (-0.23, 0.16, 30.0),
      (0.16, -0.09, 30.0),
      (-0.09, 0.035, 22.0),
      (0.035, 0.0, 18.0),
    ])
      TweenSequenceItem(
        tween: Tween(
          begin: from,
          end: to,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: weight,
      ),
  ]);
  static final _scale = Tween(
    begin: 0.72,
    end: 1.0,
  ).chain(CurveTween(curve: Curves.easeOutBack));

  bool _isFirst = true;

  void _move() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _controller.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isFirst && widget.swingsAtFirst) _move();
    _isFirst = false;
  }

  @override
  void didUpdateWidget(PutOn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.worn != widget.worn) _move();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) => widget.swings
        ? Transform.rotate(
            angle: _controller.isAnimating ? _angle.evaluate(_controller) : 0,
            alignment: Alignment.topCenter,
            child: child,
          )
        : Transform.scale(
            scale: _controller.isAnimating ? _scale.evaluate(_controller) : 1,
            child: child,
          ),
  );
}
