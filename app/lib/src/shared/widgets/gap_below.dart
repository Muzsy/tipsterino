import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Space under [child], but none while the child takes up no height: blocks that
/// hide themselves must not leave a gap behind.
class GapBelow extends SingleChildRenderObjectWidget {
  const GapBelow({super.key, this.gap = 8, required Widget super.child});

  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGapBelow(gap);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) => (renderObject as _RenderGapBelow).gap = gap;
}

class _RenderGapBelow extends RenderProxyBox {
  _RenderGapBelow(this._gap);

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  Size _withGap(Size child) =>
      child.height == 0 ? child : Size(child.width, child.height + _gap);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _withGap(Size(0, super.computeMinIntrinsicHeight(width))).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _withGap(Size(0, super.computeMaxIntrinsicHeight(width))).height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_withGap(child!.getDryLayout(constraints)));

  @override
  void performLayout() {
    child!.layout(constraints, parentUsesSize: true);
    size = constraints.constrain(_withGap(child!.size));
  }
}
