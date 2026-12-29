import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/leaderboard_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/widgets/app_sheet.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';

import '../../domain/gift.dart';
import '../gift_labels.dart';
import '../state/gifts_providers.dart';
import 'gift_picture.dart';

/// Shows a gift large, and lets its owner use it or put it away.
Future<void> showGift(BuildContext context, MonthlyGift gift) {
  final loc = AppLocalizations.of(context)!;
  return showAppSheet<void>(
    context,
    title: loc.gifts_of_month(loc.giftMonth(gift.month)),
    builder: (_) => _GiftSheet(gift),
  );
}

class _GiftSheet extends ConsumerStatefulWidget {
  const _GiftSheet(this.gift);

  final MonthlyGift gift;

  @override
  ConsumerState<_GiftSheet> createState() => _GiftSheetState();
}

class _GiftSheetState extends ConsumerState<_GiftSheet> {
  bool _isSaving = false;

  Future<void> _use({required bool isUsed}) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    // The sheet may be closed by the time it is done.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _isSaving = true);
    try {
      await ref
          .read(giftsRepositoryProvider)!
          .use(widget.gift.gift, isUsed: isUsed);
      container.invalidate(myGiftsProvider);
      if (widget.gift.gift.kind == GiftKind.avatar) {
        container
          ..invalidate(profileProvider)
          ..invalidate(leaderboardProvider);
      } else {
        container
          ..invalidate(shopProvider)
          ..invalidate(challengeProvider);
      }
      if (mounted) navigator.pop();
    } catch (error) {
      debugPrint('Using the gift failed: $error');
      if (mounted) setState(() => _isSaving = false);
      messenger.showSnackBar(SnackBar(content: Text(loc.settings_save_error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final MonthlyGift(:gift, :isOwned, :isNew, :isUsed) = widget.gift;
    final isAvatar = gift.kind == GiftKind.avatar;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          HeroBox(
            child: Column(
              spacing: 8,
              children: [
                GiftPicture(gift, width: isAvatar ? 168 : 300, isPlaying: true),
                Builder(
                  builder: (context) => Text(
                    loc.giftName(gift),
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                ),
                Text(isAvatar ? loc.gifts_avatar : loc.gifts_celebration),
              ],
            ),
          ),
          if (!isOwned)
            Text(
              widget.gift.month.isAfter(DateTime.now())
                  ? loc.gifts_coming(loc.giftMonth(widget.gift.month))
                  : loc.gifts_missed,
              textAlign: TextAlign.center,
            )
          else ...[
            if (!isUsed)
              FilledButton(
                onPressed: _isSaving ? null : () => _use(isUsed: true),
                child: Text(
                  isAvatar ? loc.gifts_use_avatar : loc.gifts_use_celebration,
                ),
              )
            else if (!isAvatar)
              OutlinedButton(
                onPressed: _isSaving ? null : () => _use(isUsed: false),
                child: Text(loc.gifts_stop_celebration),
              )
            else
              Text(loc.gifts_avatar_used, textAlign: TextAlign.center),
            if (isNew)
              OutlinedButton(
                onPressed: _isSaving ? null : () => _use(isUsed: false),
                child: Text(loc.gifts_later),
              ),
            Text(
              loc.gifts_forever,
              style: textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
