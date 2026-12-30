import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badge_picture.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/features/profile/domain/level_look.dart';
import 'package:tipsterino/src/features/profile/presentation/state/level_looks_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/widgets/level_frame.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/room_style.dart';

import '../../domain/outfit.dart';
import '../state/changing_room_providers.dart';
import '../widgets/room_scene.dart';
import '../widgets/shelves.dart';

/// Where the user changes the avatar, the shirt, the badges, the frame and the
/// title. A tap puts a thing on and saves it.
class ChangingRoomScreen extends ConsumerWidget {
  const ChangingRoomScreen({super.key});

  /// A wide window has the shelves beside the room.
  static const maxWidth = 1040.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(wardrobeProvider);
    final wardrobe = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(loc.room_title)),
      body: wardrobe != null
          ? _Room(wardrobe)
          : state.hasError
          ? MessageView.error(
              text: loc.room_load_error,
              onRetry: () => ref
                ..invalidate(profileProvider(null))
                ..invalidate(levelRewardsProvider)
                ..invalidate(myShirtProvider)
                ..invalidate(myGiftsProvider),
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

class _Room extends ConsumerStatefulWidget {
  const _Room(this.wardrobe);

  final Wardrobe wardrobe;

  @override
  ConsumerState<_Room> createState() => _RoomState();
}

class _RoomState extends ConsumerState<_Room> {
  Shelf? _shelf;
  int _badgeSlot = 0;

  void _open(Shelf shelf) => setState(() => _shelf = shelf);

  VoidCallback _tellError() {
    final messenger = ScaffoldMessenger.of(context);
    final text = AppLocalizations.of(context)!.settings_save_error;
    return () => messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _wear(Outfit outfit) => ref
      .read(outfitProvider.notifier)
      .wear(widget.wardrobe, outfit, onError: _tellError());

  @override
  Widget build(BuildContext context) {
    final wardrobe = widget.wardrobe;
    final state = ref.watch(outfitProvider);
    final outfit = state.draft ?? wardrobe.worn;
    final rewards = wardrobe.rewards;
    bool gives<T extends LevelReward>() =>
        rewards != null && rewards.rewards.any((reward) => reward is T);
    final shelves = [
      Shelf.avatar,
      if (wardrobe.shirts != null) Shelf.shirt,
      if (gives<PinReward>()) Shelf.badge,
      if (gives<FrameReward>()) ...[Shelf.frame, Shelf.title],
    ];
    final shelf = shelves.contains(_shelf)
        ? _shelf!
        : shelves.contains(Shelf.shirt)
        ? Shelf.shirt
        : Shelf.avatar;
    // There is no gap between the badges.
    final slot = _badgeSlot.clamp(0, outfit.look?.badges.length ?? 0);

    final scene = RoomScene(
      wardrobe: wardrobe,
      outfit: outfit,
      shelves: shelves,
      badgeSlot: shelf == Shelf.badge ? slot : null,
      onShelf: _open,
      onBadgeSlot: (slot) {
        setState(() => _badgeSlot = slot);
        _open(Shelf.badge);
      },
      onShuffle: () => ref
          .read(outfitProvider.notifier)
          .shuffle(wardrobe, onError: _tellError()),
      onUndo: state.previous == null
          ? null
          : () => ref
                .read(outfitProvider.notifier)
                .undo(wardrobe, onError: _tellError()),
      onGifts: ref.watch(myGiftsProvider).valueOrNull == null
          ? null
          : () => context.pushNamed('gifts'),
    );
    final tabs = _Tabs(
      wardrobe: wardrobe,
      outfit: outfit,
      shelves: shelves,
      current: shelf,
      onOpen: _open,
    );
    final things = Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      child: switch (shelf) {
        Shelf.avatar => AvatarShelf(
          wardrobe: wardrobe,
          outfit: outfit,
          onWear: _wear,
        ),
        Shelf.shirt => ShirtShelf(
          wardrobe: wardrobe,
          outfit: outfit,
          onWear: _wear,
        ),
        Shelf.badge => BadgeShelf(
          wardrobe: wardrobe,
          outfit: outfit,
          slot: slot,
          onWear: _wear,
        ),
        Shelf.frame => FrameShelf(
          wardrobe: wardrobe,
          outfit: outfit,
          onWear: _wear,
        ),
        Shelf.title => TitleShelf(
          wardrobe: wardrobe,
          outfit: outfit,
          onWear: _wear,
        ),
      },
    );
    Widget scrolling() => SingleChildScrollView(
      // Every shelf starts at its top.
      key: ValueKey(shelf),
      child: things,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final Size(:width, :height) = constraints.biggest;
        final radius = AppSkin.of(context).cardRadius;
        if (width >= 760) {
          final sceneWidth = width * 0.47;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 20,
              children: [
                SizedBox(
                  width: sceneWidth,
                  child: ClipRRect(borderRadius: radius, child: scene),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: radius,
                    child: Column(
                      children: [
                        tabs,
                        Expanded(child: _Boards(child: scrolling())),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        final sceneHeight =
            width * RoomScene.size.height / RoomScene.size.width;
        // The room stays in sight while the shelf scrolls, if there is place.
        if (height - sceneHeight >= 260) {
          return Column(
            children: [
              SizedBox(width: width, height: sceneHeight, child: scene),
              tabs,
              Expanded(child: _Boards(child: scrolling())),
            ],
          );
        }
        return _Boards(
          child: SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(width: width, height: sceneHeight, child: scene),
                tabs,
                things,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// What the things lie on.
class _Boards extends StatelessWidget {
  const _Boards({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final room = RoomStyle.of(context);
    return ColoredBox(
      color: room.shelf,
      child: SizedBox.expand(
        child: room.dots == null
            ? child
            : CustomPaint(painter: _Dots(room), child: child),
      ),
    );
  }
}

class _Dots extends CustomPainter {
  const _Dots(this.room);

  final RoomStyle room;

  @override
  void paint(Canvas canvas, Size size) {
    final step = room.dotSpacing;
    canvas
      ..clipRect(Offset.zero & size)
      ..drawPoints(
        PointMode.points,
        [
          for (var y = step / 2; y < size.height + step; y += step)
            for (var x = step / 2; x < size.width + step; x += step)
              Offset(x, y),
        ],
        Paint()
          ..color = room.dots!
          ..strokeCap = StrokeCap.round
          ..strokeWidth = room.dotRadius * 2,
      );
  }

  @override
  bool shouldRepaint(_Dots old) =>
      old.room.dots != room.dots || old.room.dotSpacing != room.dotSpacing;
}

/// The shelves by a picture of what is worn from each.
class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.wardrobe,
    required this.outfit,
    required this.shelves,
    required this.current,
    required this.onOpen,
  });

  final Wardrobe wardrobe;
  final Outfit outfit;
  final List<Shelf> shelves;
  final Shelf current;
  final ValueChanged<Shelf> onOpen;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final palette = AppSkin.of(context).palette;
    return Semantics(
      container: true,
      label: loc.room_shelves,
      child: Material(
        color: palette.card,
        child: Row(
          children: [
            for (final shelf in shelves)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: shelf == current,
                  label: _name(loc, shelf),
                  excludeSemantics: true,
                  onTap: () => onOpen(shelf),
                  child: InkWell(
                    key: ValueKey('tab_${shelf.name}'),
                    onTap: () => onOpen(shelf),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(2, 8, 2, 4),
                      decoration: BoxDecoration(
                        color: shelf == current ? palette.tint : null,
                        border: Border(
                          bottom: BorderSide(
                            color: shelf == current
                                ? palette.primary
                                : palette.cardBorder,
                            width: 4,
                          ),
                        ),
                      ),
                      child: Column(
                        spacing: 4,
                        children: [
                          SizedBox(
                            height: 36,
                            child: Center(child: _picture(context, shelf)),
                          ),
                          Text(
                            _name(loc, shelf),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: palette.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _name(AppLocalizations loc, Shelf shelf) => switch (shelf) {
    Shelf.avatar => loc.look_avatar,
    Shelf.shirt => loc.room_shirt,
    Shelf.badge => loc.room_badge,
    Shelf.frame => loc.look_frame,
    Shelf.title => loc.look_title,
  };

  Widget _picture(BuildContext context, Shelf shelf) {
    final palette = AppSkin.of(context).palette;
    final look = outfit.look == null
        ? null
        : wardrobe.rewards?.wear(outfit.look!);
    Widget icon(IconData icon) => Icon(icon, size: 28, color: palette.ink);
    return switch (shelf) {
      Shelf.avatar => ProfileAvatar.wearing(
        look: null,
        radius: 18,
        profile: FriendProfile(
          id: '',
          nickname: wardrobe.profile.nickname,
          avatarKey: outfit.avatarKey,
        ),
      ),
      Shelf.shirt => switch (wardrobe.shirtOf(outfit.shirt)) {
        final shirt? => ShirtPicture(shirt, width: 33, stillScale: 1),
        null => icon(Icons.checkroom),
      },
      Shelf.badge => switch (look?.badges.firstOrNull) {
        final badge? => BadgePicture(badge, radius: 18),
        null => icon(Icons.workspace_premium_outlined),
      },
      Shelf.frame => SizedBox.square(
        dimension: 36,
        child: switch (look?.frame) {
          final frame? => LevelRing(
            frame: frame,
            color: look?.color,
            plate: look?.plate,
          ),
          null => DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: palette.muted, width: 2),
            ),
          ),
        },
      ),
      Shelf.title => icon(Icons.badge_outlined),
    };
  }
}
