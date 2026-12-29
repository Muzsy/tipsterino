import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/badges/domain/badge.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badge_picture.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badges_card.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/shared/theme/frame_colors.dart';
import 'package:tipsterino/src/shared/widgets/app_sheet.dart';

import '../../domain/level_look.dart';
import '../level_reward_labels.dart';
import '../state/level_looks_providers.dart';

/// Lets the user choose what to wear of what the levels gave.
Future<void> showLookEditor(
  BuildContext context, {
  required FriendProfile profile,
  required LevelRewards rewards,
}) => showAppSheet<void>(
  context,
  title: AppLocalizations.of(context)!.look_change,
  builder: (_) => _LookEditor(profile: profile, rewards: rewards),
);

class _LookEditor extends ConsumerStatefulWidget {
  const _LookEditor({required this.profile, required this.rewards});

  final FriendProfile profile;
  final LevelRewards rewards;

  @override
  ConsumerState<_LookEditor> createState() => _LookEditorState();
}

class _LookEditorState extends ConsumerState<_LookEditor> {
  late FrameChoice _frame = widget.rewards.chosen.frame;
  late FrameChoice _title = widget.rewards.chosen.title;
  late FrameColor? _color = widget.rewards.chosen.color;
  late final List<BadgeCode> _badges = [
    // An earned badge can be taken away only together with its feature.
    for (final badge in widget.rewards.chosen.badges)
      if (widget.rewards.badges.contains(badge)) badge,
  ];
  bool _isSaving = false;

  LookChoice get _choice =>
      (frame: _frame, title: _title, color: _color, badges: _badges);

  Future<void> _save() async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _isSaving = true);
    try {
      await ref.read(levelLooksRepositoryProvider)!.save(_choice);
      container
        ..invalidate(lookLoaderProvider)
        ..invalidate(levelRewardsProvider);
      if (mounted) navigator.pop();
    } catch (error) {
      debugPrint('Saving the look failed: $error');
      if (mounted) setState(() => _isSaving = false);
      messenger.showSnackBar(SnackBar(content: Text(loc.settings_save_error)));
    }
  }

  void _toggle(BadgeCode badge) => setState(() {
    if (_badges.remove(badge)) return;
    // With a single place, another badge simply takes it.
    if (_badges.length >= widget.rewards.pins) _badges.removeLast();
    _badges.add(badge);
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final rewards = widget.rewards;
    final look = rewards.wear(_choice);
    final frames = [
      for (final reward in rewards.reached<FrameReward>()) reward.frame,
    ];
    final colors = [
      for (final reward in rewards.reached<ColorReward>()) reward.color,
    ];
    final frameChoices = [
      (const FrameChoice.highest(), loc.look_highest),
      for (final frame in frames)
        (FrameChoice.of(frame), loc.frameTitle(frame)),
      (const FrameChoice.none(), loc.look_none),
    ];

    Widget section(String title, List<Widget> choices) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(title, style: textTheme.titleMedium),
        Wrap(spacing: 8, runSpacing: 4, children: choices),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProfileAvatar.wearing(profile: widget.profile, look: look, radius: 48),
        const SizedBox(height: 8),
        Text(widget.profile.nickname, style: textTheme.titleLarge),
        Text(loc.lookTitle(look) ?? ''),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              if (frames.isNotEmpty) ...[
                section(loc.look_frame, [
                  for (final (choice, label) in frameChoices)
                    ChoiceChip(
                      label: Text(label),
                      selected: _frame == choice,
                      onSelected: (_) => setState(() => _frame = choice),
                    ),
                ]),
                const SizedBox(height: 16),
                section(loc.look_title, [
                  for (final (choice, label) in frameChoices)
                    ChoiceChip(
                      label: Text(label),
                      selected: _title == choice,
                      onSelected: (_) => setState(() => _title = choice),
                    ),
                ]),
                const SizedBox(height: 16),
              ],
              if (colors.isNotEmpty) ...[
                section(loc.look_color, [
                  for (final color in [null, ...colors])
                    ChoiceChip(
                      avatar: _ColorDot(color),
                      showCheckmark: false,
                      label: Text(
                        color == null
                            ? loc.look_color_page
                            : loc.frameColor(color),
                      ),
                      selected: _color == color,
                      onSelected: (_) => setState(() => _color = color),
                    ),
                ]),
                const SizedBox(height: 16),
              ],
              if (rewards.pins > 0) ...[
                section(loc.look_badges(rewards.pins), [
                  for (final badge in rewards.badges)
                    FilterChip(
                      avatar: BadgePicture(badge, radius: 12),
                      showCheckmark: false,
                      label: Text(loc.badgeName(badge)),
                      selected: _badges.contains(badge),
                      onSelected: (_) => _toggle(badge),
                    ),
                ]),
                if (rewards.badges.isEmpty) Text(loc.look_badges_empty),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _isSaving ? null : _save,
              child: Text(loc.look_save),
            ),
          ),
        ),
      ],
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot(this.color);

  /// Null for the colour of the page.
  final FrameColor? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = color?.colors ?? [scheme.primary];
    return SizedBox.square(
      dimension: 20,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // So that it stands out on the chosen one too.
          border: Border.all(color: scheme.surface, width: 2),
          gradient: SweepGradient(colors: [...colors, colors.first]),
        ),
      ),
    );
  }
}
