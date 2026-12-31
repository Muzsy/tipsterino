import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The piles with the question and the answers below them. The piles get what is left of
/// [height], so everything can be reached without scrolling while the time runs.
class MoreLessLayout extends MultiChildRenderObjectWidget {
  MoreLessLayout({
    super.key,
    required this.height,
    this.minScene = 185,
    required Widget scene,
    required Widget panel,
  }) : super(children: [scene, panel]);

  final double height;

  /// Below this the piles could not be read; the page scrolls instead.
  final double minScene;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMoreLessLayout(height, minScene);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) => (renderObject as _RenderMoreLessLayout)
    ..height = height
    ..minScene = minScene;
}

class _ParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderMoreLessLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ParentData> {
  _RenderMoreLessLayout(this._height, this._minScene);

  double _minScene;
  set minScene(double value) {
    if (value == _minScene) return;
    _minScene = value;
    markNeedsLayout();
  }

  double _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ParentData) child.parentData = _ParentData();
  }

  @override
  void performLayout() {
    final scene = firstChild!;
    final panel = lastChild!;
    final width = constraints.maxWidth;
    panel.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    scene.layout(
      BoxConstraints(
        minWidth: width,
        maxWidth: width,
        maxHeight: max(_minScene, _height - panel.size.height),
      ),
      parentUsesSize: true,
    );
    (panel.parentData! as _ParentData).offset = Offset(0, scene.size.height);
    size = constraints.constrain(
      Size(width, scene.size.height + panel.size.height),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
