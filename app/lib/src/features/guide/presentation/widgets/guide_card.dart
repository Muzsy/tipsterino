import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/app_logo.dart';

import '../../domain/guide_step.dart';
import '../state/guide_providers.dart';

/// What the guide says at [step], with its buttons.
class GuideCard extends ConsumerWidget {
  const GuideCard({
    super.key,
    required this.cardKey,
    required this.step,
    required this.onOpen,
  });

  final Key cardKey;
  final GuideStep step;

  /// Opens a screen of the app.
  final ValueChanged<String> onOpen;

  /// From this window width the menu is at the side.
  static const _sideMenuWidth = 840.0;

  /// Height of the menu at the bottom.
  static const _menuHeight = 80.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final palette = AppSkin.of(context).palette;
    final notifier = ref.read(guideProvider.notifier);
    final steps = ref.watch(guideStepsProvider);
    final isWelcome = step == GuideStep.welcome;
    final isLast = step == steps.last;
    final canPlay = ref.watch(canStartMachineGameProvider);
    final hasMenuBelow = MediaQuery.sizeOf(context).width < _sideMenuWidth;

    final title = switch (step) {
      GuideStep.welcome => switch (ref
          .watch(profileProvider(null))
          .valueOrNull
          ?.profile
          .nickname) {
        final name? => loc.guide_welcome_name(name),
        null => loc.guide_welcome,
      },
      GuideStep.play => loc.guide_play,
      GuideStep.friends => loc.guide_friends,
      GuideStep.team => loc.guide_team,
      GuideStep.shop => loc.guide_shop,
      GuideStep.ticket => loc.guide_ticket,
      GuideStep.start => loc.guide_start,
    };
    final text = switch (step) {
      GuideStep.welcome => loc.guide_welcome_text,
      GuideStep.play => loc.guide_play_text,
      GuideStep.friends => loc.guide_friends_text,
      GuideStep.team || GuideStep.shop => null,
      GuideStep.ticket => loc.guide_ticket_text,
      GuideStep.start => [
        if (canPlay) loc.guide_start_machine,
        if (ref.watch(taskBoardProvider).valueOrNull?.firstSteps.isNotEmpty ??
            false)
          loc.guide_start_steps
        else
          loc.guide_start_again,
      ].join(' '),
    };

    final shop = step == GuideStep.shop
        ? ref.watch(shopProvider).valueOrNull
        : null;
    final reasons = [
      if (step == GuideStep.team) ...[
        (const Icon(Icons.groups), loc.guide_team_together),
        (const Icon(Icons.event_busy_outlined), loc.guide_team_week_off),
        (const Icon(Icons.chat_bubble_outline), loc.guide_team_chat),
        (const Icon(Icons.emoji_events_outlined), loc.guide_team_xp),
      ],
      if (step == GuideStep.shop) ...[
        if (shop != null)
          (
            const HighFiveIcon(size: 24),
            loc.guide_shop_points(
              loc.shop_points(shop.gamePoints),
              loc.shop_points(shop.gamePoints + shop.winPoints),
            ),
          ),
        (const Icon(Icons.storefront_outlined), loc.guide_shop_items),
        (const Icon(Icons.person_outline), loc.guide_shop_place),
        (const Icon(Icons.money_off), loc.guide_shop_no_money),
      ],
    ];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          12,
          12,
          !isWelcome && hasMenuBelow ? _menuHeight + 12 : 12,
        ),
        child: Align(
          alignment: isWelcome ? Alignment.center : Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              key: cardKey,
              margin: EdgeInsets.zero,
              elevation: 8,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    if (isWelcome)
                      Center(
                        child: AppLogo(
                          height: 72,
                          color: palette.ink,
                          isIconOnly: true,
                        ),
                      ),
                    _Progress(
                      index: steps.indexOf(step),
                      count: steps.length,
                      isCentered: isWelcome,
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Semantics(
                          liveRegion: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 4,
                            children: [
                              Text(
                                title,
                                style: theme.textTheme.titleLarge,
                                textAlign: isWelcome ? TextAlign.center : null,
                              ),
                              if (text != null)
                                Text(
                                  text,
                                  textAlign: isWelcome
                                      ? TextAlign.center
                                      : null,
                                )
                              else
                                for (final (icon, reason) in reasons)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      spacing: 12,
                                      children: [
                                        IconTheme.merge(
                                          data: IconThemeData(
                                            color: palette.link,
                                          ),
                                          child: icon,
                                        ),
                                        Expanded(child: Text(reason)),
                                      ],
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    OverflowBar(
                      alignment: MainAxisAlignment.spaceBetween,
                      overflowAlignment: OverflowBarAlignment.end,
                      children: [
                        if (!isLast || canPlay)
                          TextButton(
                            onPressed: notifier.close,
                            child: Text(
                              isLast ? loc.guide_look_around : loc.guide_skip,
                            ),
                          ),
                        FilledButton(
                          onPressed: () {
                            notifier.next();
                            if (isLast && canPlay) onOpen('/machine/new');
                          },
                          child: Text(
                            isWelcome
                                ? loc.guide_begin
                                : !isLast
                                ? loc.guide_next
                                : canPlay
                                ? loc.guide_play_machine
                                : loc.guide_look_around,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({
    required this.index,
    required this.count,
    required this.isCentered,
  });

  final int index;
  final int count;
  final bool isCentered;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    return Semantics(
      label: AppLocalizations.of(context)!.guide_progress(index + 1, count),
      child: Row(
        mainAxisAlignment: isCentered
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        spacing: 4,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              width: 24,
              height: 6,
              decoration: BoxDecoration(
                color: palette.link.withValues(alpha: i <= index ? 1 : 0.25),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
    );
  }
}
