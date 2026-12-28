import 'package:flutter/material.dart';

/// A small medal with the place in it.
class PlaceMark extends StatelessWidget {
  const PlaceMark({super.key, required this.place, required this.size});

  final int place;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // The winner stands out, the other two are the same.
    final isFirst = place == 1;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isFirst ? colors.primary : colors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: isFirst ? colors.surface : colors.primary,
          width: 1.5,
        ),
      ),
      child: Text(
        '$place',
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: size * 0.6,
          height: 1,
          fontWeight: FontWeight.bold,
          color: isFirst ? colors.onPrimary : colors.primary,
        ),
      ),
    );
  }
}
