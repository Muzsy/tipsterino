import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/shop.dart';
import '../shop_labels.dart';

class EmojiPicture extends StatelessWidget {
  const EmojiPicture(this.emoji, {super.key, required this.size});

  final ShopEmoji emoji;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/emoji/${emoji.code}.svg',
    width: size,
    height: size,
    semanticsLabel: AppLocalizations.of(context)!.shopEmoji(emoji),
  );
}
