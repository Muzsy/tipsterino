import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../gift_labels.dart';
import '../state/gifts_providers.dart';
import 'gift_picture.dart';
import 'gift_sheet.dart';

/// The gift that waits for the user, nothing without one.
class NewGiftCard extends ConsumerWidget {
  const NewGiftCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final gift = ref.watch(myGiftsProvider).valueOrNull?.waiting;
    if (gift == null) return const SizedBox.shrink();
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: GiftPicture(gift.gift, width: 48),
        title: Text(loc.gifts_arrived(loc.giftMonth(gift.month))),
        subtitle: Text(loc.giftName(gift.gift)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showGift(context, gift),
      ),
    );
  }
}
