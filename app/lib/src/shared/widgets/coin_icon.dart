import 'package:flutter/material.dart';

import '../theme/app_skin.dart';

/// The sign of TippCoin, beside an amount.
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    final style = AppSkin.of(context).style;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: style.coin, shape: BoxShape.circle),
        child: Text(
          'T',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: style.displayFont,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.62,
            height: 1,
            color: style.onCoin,
          ),
        ),
      ),
    );
  }
}
