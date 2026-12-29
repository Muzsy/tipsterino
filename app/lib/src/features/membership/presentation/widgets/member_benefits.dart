import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/cups/presentation/widgets/cup_scene.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

/// What the membership gives, one picture for each. Only what is switched on.
class MemberBenefits extends ConsumerWidget {
  const MemberBenefits({super.key, required this.isMember});

  /// A member gets to each of them with a tap; others see what is free.
  final bool isMember;

  /// From this width all the posters are beside each other.
  static const _wideFrom = 600.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final style = skin.style;
    final settings = ref.watch(appSettingsProvider).valueOrNull;
    bool isOn(String key) => settings?[key] == 1;
    VoidCallback? to(String route) =>
        isMember ? () => context.pushNamed(route) : null;

    /// Nothing when a member does not get more of it. To a member the server
    /// already tells the raised limit as the general one.
    ScenePoster? limit(
      String key,
      String title,
      String route,
      String drawing,
      SceneColors colors,
    ) => switch ((settings?['member_$key'], settings?[key])) {
      (final member?, final free?)
          when member > free || (isMember && member == free) =>
        ScenePoster(
          colors: colors,
          scene: _NumberScene(number: member, drawing: drawing),
          title: title,
          semanticsLabel: '$member $title',
          hint: loc.membership_daily,
          footer: isMember
              ? null
              : _FreeLabel(loc.membership_free(free), colors),
          onTap: to(route),
          isPale: false,
        ),
      _ => null,
    };

    final machine = isOn('machine_enabled') && isOn('machine_games_enabled')
        ? limit(
            'machine_games_per_day',
            loc.membership_machine,
            'machine',
            'robot_scene',
            style.machineScene,
          )
        : null;
    final challenges = limit(
      'challenges_per_day',
      loc.membership_challenges,
      'newChallenge',
      'right',
      style.friendScene,
    );
    final hasCups = isOn('cups_enabled');
    final tiles = [
      if (isOn('own_shirt_enabled'))
        SceneTile(
          colors: style.friendScene,
          artHeight: 118,
          art: const _ShirtsArt(),
          title: loc.membership_shirt,
          onTap: to('shirt'),
        ),
      if (isOn('monthly_gifts_enabled'))
        SceneTile(
          colors: style.cupScene,
          artHeight: 118,
          art: const _GiftsArt(),
          title: loc.membership_gifts,
          subtitle: loc.membership_badge,
          onTap: to('gifts'),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = [machine, challenges].nonNulls.length + (hasCups ? 1 : 0);
        final columns = constraints.maxWidth >= _wideFrom && count > 0
            ? count
            : 2;
        final posters = [
          ?machine,
          ?challenges,
          if (hasCups)
            ScenePoster(
              colors: style.cupScene,
              scene: const CupScene(),
              title: loc.membership_cups,
              hint: loc.membership_cups_hint,
              onTap: to('newCup'),
              isPale: false,
              isFlat: count % columns == 1 || count == 1,
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardGrid(columns: columns, fillsLastRow: true, children: posters),
            CardGrid(columns: 2, fillsLastRow: true, children: tiles),
            if (isOn('tip_helper_enabled'))
              PictureRow(
                picture: 'assets/tip_helper/clipboard.svg',
                title: loc.tip_helper_title,
                text: loc.membership_past,
              ),
            if (!isMember)
              PictureRow(
                picture: 'assets/play/whistle.svg',
                title: loc.membership_fair_title,
                text: loc.membership_fair,
              ),
          ],
        );
      },
    );
  }
}

/// A card with a small picture in front of its text.
class PictureRow extends StatelessWidget {
  const PictureRow({
    super.key,
    required this.picture,
    this.title,
    required this.text,
  });

  /// The path of the asset.
  final String picture;
  final String? title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 12,
          children: [
            SvgPicture.asset(
              picture,
              width: 56,
              height: 56,
              excludeFromSemantics: true,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(text),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How many of it there are, beside the one it is played against.
class _NumberScene extends StatelessWidget {
  const _NumberScene({required this.number, required this.drawing});

  final int number;
  final String drawing;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final colors = drawing == 'right'
        ? skin.style.friendScene
        : skin.style.machineScene;
    final asset = skin.look.playAsset(drawing);
    return SceneCanvas(
      drawings: [asset],
      children: [
        Positioned.fill(
          child: PopIn(
            from: const Offset(0.6, 0),
            child: SvgPicture.asset(asset),
          ),
        ),
        Positioned(
          left: 12,
          top: 8,
          child: Text(
            '$number',
            // A part of the drawing.
            textScaler: TextScaler.noScaling,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: colors.text,
              fontSize: 52 * skin.style.displayScale,
              height: 1,
            ),
          ),
        ),
      ],
    );
  }
}

class _FreeLabel extends StatelessWidget {
  const _FreeLabel(this.text, this.colors);

  final String text;
  final SceneColors colors;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: AppSkin.of(context).controlRadius,
      border: Border.all(color: colors.text, width: 1.5),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: colors.text,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

/// A shirt with the name of the user between two others.
class _ShirtsArt extends ConsumerWidget {
  const _ShirtsArt();

  static const _left = Shirt(
    pattern: ShirtPattern.stripes,
    main: ShirtColor.white,
    second: ShirtColor.red,
    sleeves: ShirtColor.red,
    number: 7,
  );
  static const _right = Shirt(
    pattern: ShirtPattern.hoops,
    main: ShirtColor.green,
    second: ShirtColor.white,
    sleeves: ShirtColor.yellow,
    number: 9,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(profileProvider(null)).valueOrNull?.profile.nickname;
    return SizedBox(
      width: 160,
      height: 112,
      child: Stack(
        children: [
          for (final (shirt, left, angle) in [
            (_left, 2.0, -0.14),
            (_right, 98.0, 0.14),
          ])
            Positioned(
              left: left,
              bottom: 4,
              child: Transform.rotate(
                angle: angle,
                child: ShirtPicture(shirt, width: 60),
              ),
            ),
          Positioned(
            left: 34,
            bottom: 4,
            child: ShirtPicture(Shirt.initial, name: name ?? '', width: 92),
          ),
        ],
      ),
    );
  }
}

/// Three of the avatars that come this year.
class _GiftsArt extends StatelessWidget {
  const _GiftsArt();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 160,
    height: 108,
    child: Stack(
      children: [
        for (final (name, left, bottom, size) in [
          ('panda', 6.0, 12.0, 62.0),
          ('lion', 92.0, 12.0, 62.0),
          ('polar', 42.0, 20.0, 76.0),
        ])
          Positioned(
            left: left,
            bottom: bottom,
            child: Container(
              width: size,
              height: size,
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Color(0xFFFFFFFF),
                shape: BoxShape.circle,
              ),
              child: ClipOval(
                child: SvgPicture.asset('assets/gifts/$name.svg'),
              ),
            ),
          ),
      ],
    ),
  );
}
