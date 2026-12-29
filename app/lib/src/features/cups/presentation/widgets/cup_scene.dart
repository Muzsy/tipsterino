import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';

import '../../domain/cup.dart';
import 'trophy_picture.dart';

/// Three trophies that jump to their place.
class CupScene extends StatelessWidget {
  const CupScene({super.key});

  @override
  Widget build(BuildContext context) => const SceneCanvas(
    drawings: [
      'assets/trophies/ball.svg',
      'assets/trophies/stars.svg',
      'assets/trophies/classic.svg',
    ],
    children: [
      Positioned(
        left: 4,
        bottom: 6,
        child: PopIn(
          delay: Duration(milliseconds: 100),
          child: TrophyPicture(CupTrophy.ball, height: 78),
        ),
      ),
      Positioned(
        right: 4,
        bottom: 6,
        child: PopIn(
          delay: Duration(milliseconds: 200),
          child: TrophyPicture(CupTrophy.stars, height: 78),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 2,
        child: Center(
          child: PopIn(child: TrophyPicture(CupTrophy.classic, height: 118)),
        ),
      ),
    ],
  );
}
