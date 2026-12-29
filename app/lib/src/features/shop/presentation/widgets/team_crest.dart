import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/shop.dart';

/// The crest of a team of friends, for a hero box. The name has to be beside it
/// as text.
class TeamCrest extends StatelessWidget {
  const TeamCrest(this.crest, {super.key, this.size = 48});

  /// Null for the plain one with a ball.
  final ShopProduct? crest;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    return ExcludeSemantics(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.shield, size: size, color: palette.onHero),
          Icon(
            switch (crest) {
              ShopProduct.crestFire => Icons.local_fire_department,
              ShopProduct.crestBolt => Icons.bolt,
              ShopProduct.crestPaw => Icons.pets,
              ShopProduct.crestRocket => Icons.rocket_launch,
              ShopProduct.crestAnchor => Icons.anchor,
              _ => Icons.sports_soccer,
            },
            size: size * 0.48,
            color: palette.hero,
          ),
        ],
      ),
    );
  }
}
