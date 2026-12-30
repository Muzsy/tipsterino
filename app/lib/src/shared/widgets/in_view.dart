import 'package:flutter/material.dart';

/// Stops the animations of [child] while it is scrolled out of the page.
class InView extends StatefulWidget {
  const InView({super.key, required this.child});

  final Widget child;

  @override
  State<InView> createState() => _InViewState();
}

class _InViewState extends State<InView> {
  ScrollableState? _page;
  ScrollPosition? _position;
  bool _isIn = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The place can change with the size of the window.
    MediaQuery.sizeOf(context);
    _page = Scrollable.maybeOf(context);
    if (_position != _page?.position) {
      _position?.removeListener(_check);
      _position = _page?.position;
      _position?.addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    super.dispose();
  }

  void _check() {
    if (!mounted) return;
    final box = context.findRenderObject();
    final page = _page?.context.findRenderObject();
    if (box is! RenderBox || page is! RenderBox) return;
    if (!box.hasSize || !page.hasSize) return;
    final place = box.localToGlobal(Offset.zero, ancestor: page) & box.size;
    final isIn = place.overlaps(Offset.zero & page.size);
    if (isIn != _isIn) setState(() => _isIn = isIn);
  }

  @override
  Widget build(BuildContext context) =>
      TickerMode(enabled: _isIn, child: widget.child);
}
