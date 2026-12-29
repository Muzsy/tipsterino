import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import 'package:tipsterino/src/features/teams/presentation/state/teams_providers.dart';

import '../../domain/shop.dart';
import '../shop_labels.dart';
import '../state/shop_providers.dart';
import 'high_five_icon.dart';
import 'styled_hero_box.dart';
import 'team_crest.dart';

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
    return switch (result) {
      PurchaseResult.bought => null,
      PurchaseResult.priceChanged => loc.shop_price_changed,
      PurchaseResult.notEnough => loc.shop_not_enough,
      PurchaseResult.notAvailable => loc.shop_not_available,
    };
  });

  Future<void> _use(ShopItem item) => _run(() async {
    await ref
        .read(shopRepositoryProvider)!
        .use(item.product.kind, item.isUsed ? null : item.product);
    return null;
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final shop = ref.watch(shopProvider).valueOrNull;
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
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          _Preview(item.product),
          if (!item.isOwned) ...[
            FilledButton.icon(
              onPressed: _isSending || missing > 0 ? null : () => _buy(item),
              icon: const HighFiveIcon(),
              label: Text(loc.shop_buy(loc.shop_points(item.price))),
            ),
            if (missing > 0)
              Text(
                loc.shop_missing(loc.shop_points(missing)),
                textAlign: TextAlign.center,
              ),
          ] else if (item.product.kind == ShopItemKind.phrases)
            Text(loc.shop_phrases_owned, textAlign: TextAlign.center)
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

class _Preview extends StatelessWidget {
  const _Preview(this.product);

  final ShopProduct product;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    if (product.kind == ShopItemKind.phrases) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          for (final phrase in ChallengePhrase.values)
            if (phrase.pack == product) Text(loc.challengePhrase(phrase)),
        ],
      );
    }
    if (product.kind == ShopItemKind.teamCrest) {
      return StyledHeroBox(child: Center(child: TeamCrest(product, size: 96)));
    }
    final isCard = product.kind == ShopItemKind.challengeCard;
    return StyledHeroBox(
      card: isCard ? product : null,
      celebration: isCard ? null : product,
      child: SizedBox(
        height: 120,
        child: Center(
          child: Builder(
            builder: (context) => Text(
              isCard ? loc.challenges_one : loc.challenges_status_won,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
      ),
    );
  }
}
