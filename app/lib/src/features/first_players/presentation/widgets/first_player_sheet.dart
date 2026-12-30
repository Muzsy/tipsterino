import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/app_sheet.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';

import '../state/first_players_providers.dart';
import 'first_player_badge.dart';
import 'ice_block.dart';

/// Shows the shirt and the badge of the first players to their owner. A new one
/// has to be freed from the ice first.
Future<void> showFirstPlayer(
  BuildContext context, {
  required String userId,
  required bool isNew,
}) {
  final loc = AppLocalizations.of(context)!;
  return showAppSheet<void>(
    context,
    title: isNew ? loc.og_surprise : loc.og_name,
    builder: (_) => _FirstPlayerSheet(userId: userId, isNew: isNew),
  );
}

class _FirstPlayerSheet extends ConsumerStatefulWidget {
  const _FirstPlayerSheet({required this.userId, required this.isNew});

  final String userId;
  final bool isNew;

  @override
  ConsumerState<_FirstPlayerSheet> createState() => _FirstPlayerSheetState();
}

class _FirstPlayerSheetState extends ConsumerState<_FirstPlayerSheet>
    with TickerProviderStateMixin {
  static const _hits = 3;
  static const _stageHeight = 264.0;

  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final _shards = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late int _hitCount = widget.isNew ? 0 : _hits;
  bool _isSaving = false;

  @override
  void dispose() {
    _shake.dispose();
    _shards.dispose();
    super.dispose();
  }

  void _hit() {
    final isStill = MediaQuery.disableAnimationsOf(context);
    setState(() => _hitCount++);
    if (_hitCount < _hits) {
      if (!isStill) _shake.forward(from: 0);
      return;
    }
    if (!isStill) _shards.forward();
    _open();
  }

  /// It is theirs from now on, whichever button comes next. When this fails, the
  /// ice waits on the home page again.
  Future<void> _open() async {
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await ref.read(firstPlayersRepositoryProvider)!.open(isWorn: false);
      container
        ..invalidate(myFirstPlayerProvider)
        ..invalidate(isFirstPlayerProvider)
        ..invalidate(shopProvider);
    } catch (error) {
      debugPrint('Opening the ice failed: $error');
    }
  }

  Future<void> _wear({required bool isWorn}) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    // The sheet may be closed by the time it is done.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _isSaving = true);
    try {
      if (isWorn) {
        await ref.read(firstPlayersRepositoryProvider)!.open(isWorn: true);
      } else {
        await ref.read(shopRepositoryProvider)!.use(ShopItemKind.shirt, null);
      }
      container
        ..invalidate(myFirstPlayerProvider)
        ..invalidate(isFirstPlayerProvider)
        ..invalidate(shopProvider)
        ..invalidate(shirtLoaderProvider)
        ..invalidate(myShirtProvider);
      if (mounted) navigator.pop();
    } catch (error) {
      debugPrint('Changing the shirt failed: $error');
      if (!mounted) return;
      setState(() => _isSaving = false);
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(loc.settings_save_error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isFree = _hitCount >= _hits;
    final hasShirts = ref.watch(shirtLoaderProvider) != null;
    final isWorn =
        ref.watch(shirtProvider(widget.userId)).valueOrNull?.pattern ==
        ShirtPattern.og;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          HeroBox(
            child: Builder(
              builder: (context) => Column(
                spacing: 8,
                children: [
                  if (isFree) _free(context) else _frozen(loc),
                  Text(
                    isFree ? loc.og_won_title : loc.og_someone,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppSkin.of(context).palette.heroFigure,
                    ),
                  ),
                  Semantics(
                    liveRegion: true,
                    child: Text(switch (_hitCount) {
                      0 => loc.og_ice_0,
                      1 => loc.og_ice_1,
                      2 => loc.og_ice_2,
                      _ => loc.og_won_text,
                    }, textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
          ),
          if (isFree) ...[
            if (hasShirts && isWorn)
              OutlinedButton(
                onPressed: _isSaving ? null : () => _wear(isWorn: false),
                child: Text(loc.shirt_remove),
              )
            else if (hasShirts)
              FilledButton(
                onPressed: _isSaving ? null : () => _wear(isWorn: true),
                child: Text(loc.og_wear),
              ),
            if (widget.isNew)
              OutlinedButton(
                onPressed: _isSaving ? null : () => Navigator.pop(context),
                child: Text(loc.og_later),
              ),
          ],
        ],
      ),
    );
  }

  Widget _frozen(AppLocalizations loc) => Semantics(
    button: true,
    label: loc.og_ice_0,
    excludeSemantics: true,
    onTap: _hit,
    child: InkWell(
      onTap: _hit,
      child: SizedBox(
        height: _stageHeight,
        child: Center(
          child: AnimatedBuilder(
            animation: _shake,
            builder: (context, child) {
              final swing = sin(_shake.value * 2 * pi);
              return Transform.translate(
                offset: Offset(-7 * swing, 0),
                child: Transform.rotate(angle: -0.035 * swing, child: child),
              );
            },
            child: IceBlock(cracks: _hitCount, width: 256),
          ),
        ),
      ),
    ),
  );

  Widget _free(BuildContext context) {
    final name = ref.watch(profileProvider(null)).valueOrNull?.profile.nickname;
    Duration after(int milliseconds) =>
        widget.isNew ? Duration(milliseconds: milliseconds) : Duration.zero;
    return ExcludeSemantics(
      child: SizedBox(
        width: 340,
        height: _stageHeight,
        child: FittedBox(
          child: SizedBox(
            width: 340,
            height: _stageHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  top: 2,
                  child: PopIn(
                    delay: after(500),
                    child: Transform.rotate(
                      angle: -0.12,
                      child: ShirtPicture(
                        ReadyShirt.og.shirt,
                        name: name ?? '',
                        width: 138,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: PopIn(
                    delay: after(750),
                    child: Transform.rotate(
                      angle: 0.1,
                      child: const FirstPlayerBadge(height: 146),
                    ),
                  ),
                ),
                Positioned(
                  left: 78,
                  bottom: 0,
                  width: 184,
                  height: 178,
                  child: PopIn(
                    child: SvgPicture.asset(
                      AppSkin.of(context).look.playAsset('og_duck'),
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: IceShardsPainter(_shards)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
