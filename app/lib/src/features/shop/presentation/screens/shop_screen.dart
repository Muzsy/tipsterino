import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/surprises/surprises.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/app_sheet.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/shop.dart';
import '../shop_labels.dart';
import '../state/shop_providers.dart';
import '../widgets/duck_icon.dart';
import '../widgets/shop_item_sheet.dart';
import '../widgets/shop_preview.dart';
import '../widgets/ticket_rescue_picture.dart';

/// The points of the user, how to get more, and what they can buy.
class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  /// While something moves on the page, the rest of it is shown as images. A
  /// browser would draw every picture again in each frame.
  final _still = SnapshotController();

  @override
  void dispose() {
    _still.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(shopProvider, (_, _) => _still.clear());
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
                  GuideTarget(
                    spot: GuideSpot.shop,
                    child: _Header(shop, still: _still),
                  ),
                  for (final kind in ShopItemKind.values)
                    ..._section(context, loc, shop, kind),
                  if (ref.watch(ticketRescueEnabledProvider))
                    SnapshotWidget(controller: _still, child: const _Rescue()),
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
          ? MessageView.error(
              text: loc.shop_load_error,
              onRetry: () => ref.invalidate(shopProvider),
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
        if (item.product == ShopProduct.shirtOg) ...[
          SnapshotWidget(controller: _still, child: _OgTile(item)),
          const SizedBox(height: 8),
        ],
      _Tiles(
        still: _still,
        columns: switch (kind) {
          ShopItemKind.emoji => 1,
          ShopItemKind.teamCrest => 3,
          _ => 2,
        },
        children: [
          for (final item in items)
            if (item.product != ShopProduct.shirtOg) _ItemTile(item),
        ],
      ),
    ];
  }
}

/// Rows of equally wide tiles. A last row with fewer of them is filled as well.
/// With large text there is one in a row.
class _Tiles extends StatelessWidget {
  const _Tiles({
    required this.still,
    required this.columns,
    required this.children,
  });

  final SnapshotController still;
  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final columns = MediaQuery.textScalerOf(context).scale(10) > 14
        ? 1
        : this.columns;
    return Column(
      spacing: 8,
      children: [
        for (var i = 0; i < children.length; i += columns)
          SnapshotWidget(
            controller: still,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  for (final child in children.skip(i).take(columns))
                    Expanded(child: child),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

Future<void> _open(BuildContext context, ShopItem item) => showAppSheet<void>(
  context,
  title: AppLocalizations.of(context)!.shopProduct(item.product),
  builder: (_) => ShopItemSheet(item.product),
);

/// An item with its picture. The picture says nothing to a screen reader that
/// the name does not, except for the emoji.
class _ItemTile extends StatelessWidget {
  const _ItemTile(this.item);

  final ShopItem item;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context, item),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
            children: [
              ExcludeSemantics(
                excluding: item.product.kind != ShopItemKind.emoji,
                child: ShopPreview(item.product),
              ),
              _TileFooter(
                isNarrow: item.product.kind == ShopItemKind.teamCrest,
                name: loc.shopProduct(item.product),
                state: item.isOwned
                    ? _Owned(isUsed: item.isUsed)
                    : _Price(item.price),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The shirt of the first players, in the shop of its owner only.
class _OgTile extends StatelessWidget {
  const _OgTile(this.item);

  final ShopItem item;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context, item),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              HeroBox(
                child: Row(
                  spacing: 16,
                  children: [
                    ExcludeSemantics(
                      child: ShirtPicture(ReadyShirt.og.shirt, width: 116),
                    ),
                    Expanded(
                      child: Builder(
                        builder: (context) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Text(
                              loc.og_name,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(loc.og_not_sold),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _Owned(isUsed: item.isUsed),
            ],
          ),
        ),
      ),
    );
  }
}

/// The name and the price beside each other, or below each other in a narrow tile.
class _TileFooter extends StatelessWidget {
  const _TileFooter({
    required this.name,
    required this.state,
    this.isNarrow = false,
  });

  final bool isNarrow;

  final String name;
  final Widget state;

  @override
  Widget build(BuildContext context) {
    final text = Text(name, style: Theme.of(context).textTheme.titleSmall);
    return isNarrow
        ? Column(spacing: 4, children: [text, state])
        : Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [text, state],
          );
  }
}

class _Owned extends StatelessWidget {
  const _Owned({required this.isUsed});

  final bool isUsed;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final color = AppSkin.of(context).palette.success;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        ExcludeSemantics(
          child: Icon(
            isUsed ? Icons.check_circle : Icons.check,
            size: 18,
            color: color,
          ),
        ),
        Flexible(
          child: Text(
            isUsed ? loc.shop_used : loc.shop_owned,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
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
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                const TicketRescuePicture(),
                _TileFooter(name: loc.rescue_item, state: _Price(price)),
              ],
            ),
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
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final color = skin.palette.onAccent;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: skin.palette.accent,
        borderRadius: skin.controlRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Text(
              '$price',
              semanticsLabel: AppLocalizations.of(context)!.shop_points(price),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: color),
            ),
            IconTheme.merge(
              data: IconThemeData(color: color),
              child: const DuckIcon(size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerStatefulWidget {
  const _Header(this.shop, {required this.still});

  final Shop shop;
  final SnapshotController still;

  @override
  ConsumerState<_Header> createState() => _HeaderState();
}

class _HeaderState extends ConsumerState<_Header> {
  bool _hasDucklings = false;

  Future<void> _poke(int count) async {
    if (count < Pokeable.pokes || _hasDucklings) return;
    // Once for a player, ever.
    final found = await findSurprise(ref, Surprise.ducks);
    if (mounted && found == 1) _showDucklings(true);
  }

  void _showDucklings(bool isShown) {
    widget.still.allowSnapshotting = isShown;
    setState(() => _hasDucklings = isShown);
  }

  @override
  Widget build(BuildContext context) {
    final box = SnapshotWidget(controller: widget.still, child: _box(context));
    return Stack(
      children: [
        box,
        if (_hasDucklings)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: DucklingParade.height,
            child: ClipRRect(
              borderRadius: AppSkin.of(context).cardRadius,
              child: DucklingParade(onDone: () => _showDucklings(false)),
            ),
          ),
      ],
    );
  }

  Widget _box(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final shop = widget.shop;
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
                    Pokeable(
                      onPoke: ref.watch(surprisesEnabledProvider)
                          ? _poke
                          : null,
                      child: const DuckIcon(size: 46),
                    ),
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
