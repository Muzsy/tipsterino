import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import 'package:tipsterino/src/features/hats/hats.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/teams/presentation/state/teams_providers.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';

import '../../domain/shop.dart';
import '../shop_labels.dart';
import '../state/shop_providers.dart';
import 'duck_icon.dart';
import 'duck_splash.dart';
import 'shop_preview.dart';

/// Shows one item the way others will see it, to buy it or to put it on.
class ShopItemSheet extends ConsumerStatefulWidget {
  const ShopItemSheet(this.product, {super.key});

  final ShopProduct product;

  @override
  ConsumerState<ShopItemSheet> createState() => _ShopItemSheetState();
}

class _ShopItemSheetState extends ConsumerState<ShopItemSheet> {
  bool _isSending = false;

  /// In the sheet, because a message at the bottom of the screen is behind it.
  String? _error;

  /// How it was before the purchase, while the ducks are flying.
  Shop? _before;
  bool _isJustBought = false;

  Future<void> _run(Future<String?> Function() action) async {
    final loc = AppLocalizations.of(context)!;
    setState(() {
      _isSending = true;
      _error = null;
    });
    String? error;
    try {
      error = await action();
    } catch (e) {
      debugPrint('The shop failed: $e');
      error = loc.unknown_error_try_again;
    }
    if (!mounted) return;
    ref.invalidate(shopProvider);
    if (widget.product.kind == ShopItemKind.teamCrest) {
      ref
        ..invalidate(teamProvider)
        ..invalidate(teamMatchProvider);
    }
    if (widget.product.kind == ShopItemKind.shirt) {
      ref
        ..invalidate(shirtLoaderProvider)
        ..invalidate(myShirtProvider);
    }
    if (widget.product.kind == ShopItemKind.hat) {
      ref
        ..invalidate(hatLoaderProvider)
        ..invalidate(myHatsProvider);
    }
    try {
      await ref.read(shopProvider.future);
    } catch (_) {
      // The screen behind tells it.
    }
    if (!mounted) return;
    setState(() {
      _isSending = false;
      _error = error;
    });
  }

  Future<void> _buy(ShopItem item) => _run(() async {
    final loc = AppLocalizations.of(context)!;
    final result = await ref
        .read(shopRepositoryProvider)!
        .buy(item.product, price: item.price);
    if (result == PurchaseResult.bought && mounted) await _celebrate();
    return switch (result) {
      PurchaseResult.bought => null,
      PurchaseResult.priceChanged => loc.shop_price_changed,
      PurchaseResult.notEnough => loc.shop_not_enough,
      PurchaseResult.notAvailable => loc.shop_not_available,
    };
  });

  /// The new state is loaded meanwhile, and shown once the ducks are gone.
  Future<void> _celebrate() async {
    setState(() => _before = ref.read(shopProvider).valueOrNull);
    ref.invalidate(shopProvider);
    await showDuckSplash(context);
    if (!mounted) return;
    setState(() {
      _before = null;
      _isJustBought = true;
    });
  }

  Future<void> _use(ShopItem item) => _run(() async {
    await ref
        .read(shopRepositoryProvider)!
        .use(item.product.kind, item.isUsed ? null : item.product);
    return null;
  });

  /// About something of a collection. Null for what is sold all year.
  String? _seasonNote(AppLocalizations loc, Shop shop, ShopItem item) {
    if (item.season == null) return null;
    if (!item.isSold) return loc.shop_season_over;
    if (item.isOwned) return loc.shop_season_kept;
    final current = shop.season;
    return current == null
        ? null
        : loc.shop_season_item(loc.shopUntil(current.day));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final current = ref.watch(shopProvider).valueOrNull;
    final shop = _before ?? current;
    final item = shop?.items
        .where((item) => item.product == widget.product)
        .firstOrNull;
    if (shop == null || item == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(loc.shop_not_available),
      );
    }
    final missing = item.price - shop.balance;
    final preview = ShopPreview(item.product, isLarge: true);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          _isJustBought ? PopIn(child: preview) : preview,
          if (!item.isOwned) ...[
            FilledButton.icon(
              onPressed: _isSending || missing > 0 ? null : () => _buy(item),
              icon: const DuckIcon(),
              label: Text(loc.shop_buy(loc.shop_points(item.price))),
            ),
            if (missing > 0)
              Text(
                loc.shop_missing(loc.shop_points(missing)),
                textAlign: TextAlign.center,
              ),
          ] else if (item.product.kind == ShopItemKind.emoji)
            Text(loc.shop_emoji_owned, textAlign: TextAlign.center)
          else if (!item.canUse)
            Text(loc.shop_crest_captain, textAlign: TextAlign.center)
          else if (item.isUsed)
            OutlinedButton(
              onPressed: _isSending ? null : () => _use(item),
              child: Text(loc.shop_take_off),
            )
          else
            FilledButton(
              onPressed: _isSending ? null : () => _use(item),
              child: Text(loc.shop_use),
            ),
          if (_seasonNote(loc, shop, item) case final note?)
            Text(note, textAlign: TextAlign.center),
          if (_error case final error?)
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
