import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/app_sheet.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/shop.dart';
import '../shop_labels.dart';
import '../state/shop_providers.dart';
import '../widgets/high_five_icon.dart';
import '../widgets/shop_item_sheet.dart';

/// The points of the user, how to get more, and what they can buy.
class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(shopProvider);
    final shop = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(loc.shop_title)),
      body: shop != null
          ? RefreshIndicator(
              onRefresh: () async {
                try {
                  ref.invalidate(shopProvider);
                  await ref.read(shopProvider.future);
                } catch (_) {
                  // The last known state stays on screen.
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _Header(shop),
                  for (final kind in ShopItemKind.values)
                    ..._section(context, loc, shop, kind),
                  if (ref.watch(ticketRescueEnabledProvider)) const _Rescue(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      loc.shop_no_money,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            )
          : state.hasError && !state.isLoading
          ? MessageView(
              text: loc.shop_load_error,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(shopProvider),
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }

  List<Widget> _section(
    BuildContext context,
    AppLocalizations loc,
    Shop shop,
    ShopItemKind kind,
  ) {
    final items = shop.items.where((item) => item.product.kind == kind);
    if (items.isEmpty) return const [];
    return [
      const SizedBox(height: 8),
      SectionTitle(loc.shopKind(kind)),
      Text(loc.shopKindHint(kind)),
      const SizedBox(height: 8),
      for (final item in items)
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            title: Text(loc.shopProduct(item.product)),
            subtitle: item.isOwned
                ? Text(item.isUsed ? loc.shop_used : loc.shop_owned)
                : null,
            trailing: item.isOwned
                ? const Icon(Icons.check)
                : _Price(item.price),
            onTap: () => showAppSheet<void>(
              context,
              title: loc.shopProduct(item.product),
              builder: (_) => ShopItemSheet(item.product),
            ),
          ),
        ),
    ];
  }
}

/// What "VAR" is and costs. It is asked for on the page of a ticket.
class _Rescue extends ConsumerWidget {
  const _Rescue();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final settings = ref.watch(appSettingsProvider).valueOrNull;
    final price = settings?['ticket_rescue_price'];
    final minTips = settings?['ticket_rescue_min_tips'];
    final maxPayout = settings?['ticket_rescue_max_payout'];
    final perMonth = settings?['ticket_rescues_per_month'];
    if (price == null ||
        minTips == null ||
        maxPayout == null ||
        perMonth == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        SectionTitle(loc.rescue_title),
        Text(loc.rescue_hint(minTips, loc.coins(maxPayout), perMonth)),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            title: Text(loc.rescue_item),
            trailing: _Price(price),
          ),
        ),
      ],
    );
  }
}

class _Price extends StatelessWidget {
  const _Price(this.price);

  final int price;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      Text('$price', style: Theme.of(context).textTheme.titleMedium),
      const HighFiveIcon(size: 20),
    ],
  );
}

class _Header extends StatelessWidget {
  const _Header(this.shop);

  final Shop shop;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return HeroBox(
      child: Builder(
        builder: (context) {
          final textTheme = Theme.of(context).textTheme;
          final figure = AppSkin.of(context).palette.heroFigure;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              IconTheme.merge(
                data: IconThemeData(color: figure),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 8,
                  children: [
                    const HighFiveIcon(size: 32),
                    Flexible(
                      child: Text(
                        loc.shop_points(shop.balance),
                        style: textTheme.headlineSmall?.copyWith(color: figure),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                loc.shop_how(
                  loc.shop_points(shop.gamePoints),
                  loc.shop_points(shop.gamePoints + shop.winPoints),
                ),
                textAlign: TextAlign.center,
              ),
              Text(
                loc.shop_week(
                  shop.challenges,
                  shop.maxChallenges,
                  shop.machine,
                  shop.maxMachine,
                ),
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}
