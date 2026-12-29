import 'package:flutter/material.dart';

/// The sign of the points of the shop, in the colour of the text beside it.
class HighFiveIcon extends StatelessWidget {
  const HighFiveIcon({super.key, this.size});

  final double? size;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: Icon(Icons.back_hand, size: size));
}
