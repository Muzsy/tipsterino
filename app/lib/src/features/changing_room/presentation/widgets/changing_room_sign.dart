import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/room_style.dart';

import 'hanger.dart';
import 'put_on.dart';

/// The way to the changing room: a sign on a hanger, hung on the edge above it.
/// Every look has its own.
class ChangingRoomSign extends StatelessWidget {
  const ChangingRoomSign(this.onTap, {super.key});

  final VoidCallback onTap;

  static const _hangerWidth = 74.0;

  @override
  Widget build(BuildContext context) {
    final room = RoomStyle.of(context);
    final title = AppLocalizations.of(context)!.room_title;
    return PutOn(
      worn: null,
      swings: true,
      swingsAtFirst: true,
      child: Semantics(
        button: true,
        label: title,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Padding(
              // A bigger place for the finger.
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: _hangerWidth,
                    height: Hanger.heightFor(_hangerWidth),
                    child: Image.asset(
                      AppSkin.of(context).look.signHangerAsset,
                      color: room.signHanger,
                      fit: BoxFit.fitWidth,
                      alignment: Alignment.topCenter,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                  Transform.rotate(
                    angle: room.plateTilt,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: room.sign,
                      child: Text(
                        title,
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(color: room.onSign),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
