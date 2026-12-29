import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shop/domain/shop.dart';
import 'package:tipsterino/src/features/shop/presentation/widgets/celebration_painter.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

/// The card of the user in the club: who it is of, the badge, and what the
/// membership is like.
class MemberCard extends ConsumerWidget {
  const MemberCard({
    super.key,
    required this.months,
    required this.title,
    required this.lines,
    required this.isNew,
  });

  final int months;
  final String title;
  final List<String> lines;

  /// Confetti for who has just joined.
  final bool isNew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppSkin.of(context).style.friendScene;
    final profile = ref.watch(profileProvider(null)).valueOrNull?.profile;
    return ScenePanel(
      colors: colors,
      child: Stack(
        children: [
          DecoratedBox(
            // The pattern fades out behind the text.
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colors.ground, colors.ground.withValues(alpha: 0)],
                stops: const [0.45, 0.85],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Builder(
                      // The colours of the text are those of the card.
                      builder: (context) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          if (profile != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                spacing: 10,
                                children: [
                                  ProfileAvatar(profile: profile, radius: 24),
                                  Expanded(
                                    child: Text(
                                      profile.nickname,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Text(
                            title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          for (final line in lines) Text(line),
                        ],
                      ),
                    ),
                  ),
                  PopIn(
                    delay: const Duration(milliseconds: 200),
                    child: ExcludeSemantics(
                      child: ClubBadge(months, height: 112),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isNew)
            const Positioned.fill(child: IgnorePointer(child: _Confetti())),
        ],
      ),
    );
  }
}

/// Falls once. With animations switched off there is none.
class _Confetti extends StatefulWidget {
  const _Confetti();

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: CelebrationPainter.duration,
  );
  bool _hasStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted || MediaQuery.disableAnimationsOf(context)) return;
    _hasStarted = true;
    _progress.forward();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: CelebrationPainter(ShopProduct.celebrationConfetti, _progress),
  );
}
