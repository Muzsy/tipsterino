import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

typedef QuickGameFriend = ({FriendProfile profile, bool isHere});

/// The opening screen layout shared by the quick games.
class QuickGameSetup extends StatelessWidget {
  const QuickGameSetup({
    super.key,
    required this.onRefresh,
    required this.children,
  });

  final RefreshCallback onRefresh;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          children: children,
        ),
      ),
    ),
  );
}

/// Each game supplies its available opponents and handles starting the match.
class QuickGameOpponents extends StatefulWidget {
  const QuickGameOpponents({
    super.key,
    required this.friends,
    required this.hint,
    required this.onPlayFriends,
    this.maxFriends = 1,
    this.isStarting = false,
    this.onSelectionChanged,
    this.friendAction,
    this.machineHint,
    this.onPlayMachine,
  });

  final List<QuickGameFriend> friends;
  final String hint;
  final ValueChanged<List<QuickGameFriend>> onPlayFriends;
  final int maxFriends;
  final bool isStarting;
  final VoidCallback? onSelectionChanged;
  final String Function(QuickGameFriend friend)? friendAction;

  /// When present, the machine card remains visible even if its action is used up.
  final String? machineHint;
  final VoidCallback? onPlayMachine;

  @override
  State<QuickGameOpponents> createState() => _QuickGameOpponentsState();
}

class _QuickGameOpponentsState extends State<QuickGameOpponents> {
  final _chosen = <String>{};

  @override
  void didUpdateWidget(covariant QuickGameOpponents oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.friends != widget.friends) {
      final current = {for (final friend in widget.friends) friend.profile.id};
      _chosen.removeWhere((id) => !current.contains(id));
    }
  }

  void _select(String id) {
    setState(() {
      if (!_chosen.remove(id)) {
        if (widget.maxFriends == 1) _chosen.clear();
        _chosen.add(id);
      }
    });
    widget.onSelectionChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final selected = [
      for (final friend in widget.friends)
        if (_chosen.contains(friend.profile.id)) friend,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(loc.penalty_opponents),
        if (widget.machineHint case final hint?) ...[
          _MachineCard(
            hint: hint,
            onTap: widget.isStarting ? null : widget.onPlayMachine,
          ),
          SectionTitle(loc.more_less_friends),
        ],
        if (widget.friends.isEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(loc.penalty_no_friends, style: textTheme.bodySmall),
          ),
          OutlinedButton(
            onPressed: () => context.pushNamed('friends'),
            child: Text(loc.penalty_add_friend),
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(widget.hint, style: textTheme.bodySmall),
          ),
          LayoutBuilder(
            builder: (context, constraints) => CardGrid(
              columns: (constraints.maxWidth ~/ 116).clamp(3, 5),
              children: [
                for (final friend in widget.friends)
                  _FriendCard(
                    key: ValueKey(friend.profile.id),
                    friend: friend,
                    isChosen: _chosen.contains(friend.profile.id),
                    onTap:
                        widget.isStarting ||
                            (widget.maxFriends > 1 &&
                                selected.length >= widget.maxFriends &&
                                !_chosen.contains(friend.profile.id))
                        ? null
                        : () => _select(friend.profile.id),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: widget.isStarting || selected.isEmpty
                ? null
                : () => widget.onPlayFriends(selected),
            child: Text(
              selected.isEmpty
                  ? loc.more_less_choose_friend
                  : widget.friendAction?.call(selected.first) ??
                        loc.more_less_play_friends(selected.length),
            ),
          ),
        ],
      ],
    );
  }
}

class _MachineCard extends StatelessWidget {
  const _MachineCard({required this.hint, required this.onTap});

  final String hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            spacing: 12,
            children: [
              const PenaltyFace(profile: null, size: 52),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loc.penalty_machine, style: textTheme.titleMedium),
                    Text(hint, style: textTheme.bodySmall),
                  ],
                ),
              ),
              FilledButton(onPressed: onTap, child: Text(loc.penalty_play)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FriendCard extends StatelessWidget {
  const _FriendCard({
    super.key,
    required this.friend,
    required this.isChosen,
    required this.onTap,
  });

  final QuickGameFriend friend;
  final bool isChosen;

  /// Null when there are enough already.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final palette = AppSkin.of(context).palette;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      selected: isChosen,
      button: true,
      enabled: onTap != null,
      child: Card(
        clipBehavior: Clip.antiAlias,
        color: isChosen ? palette.tint : null,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      PenaltyFace(profile: friend.profile, size: 54),
                      Text(
                        friend.profile.nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 5,
                        children: [
                          Icon(
                            friend.isHere
                                ? Icons.circle
                                : Icons.circle_outlined,
                            size: 10,
                            color: friend.isHere
                                ? palette.success
                                : palette.muted,
                          ),
                          Flexible(
                            child: Text(
                              friend.isHere
                                  ? loc.more_less_here
                                  : loc.more_less_away,
                              style: textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (isChosen)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Icon(Icons.check_circle, color: palette.success),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
