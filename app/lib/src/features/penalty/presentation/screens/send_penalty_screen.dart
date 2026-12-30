import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/domain/bet_slip.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/penalty_duel.dart';
import '../start_penalty.dart';
import '../state/penalty_providers.dart';
import '../widgets/penalty_scene.dart';

/// Five shots and five dives in advance, for a friend who is not here.
class SendPenaltyScreen extends ConsumerStatefulWidget {
  const SendPenaltyScreen({super.key, required this.friendId});

  final String friendId;

  @override
  ConsumerState<SendPenaltyScreen> createState() => _SendPenaltyScreenState();
}

class _SendPenaltyScreenState extends ConsumerState<SendPenaltyScreen> {
  final _shots = <PenaltyDirection>[];
  final _dives = <PenaltyDirection>[];
  bool _isDiving = false;
  bool _isSending = false;

  /// The same for every try, so a lost answer cannot send two.
  final _requestId = newRequestId();

  List<PenaltyDirection> get _chosen => _isDiving ? _dives : _shots;

  Future<void> _send(FriendProfile friend) async {
    setState(() => _isSending = true);
    final duel = await startPenalty(
      context,
      ref,
      friend: friend,
      sent: (shots: _shots, dives: _dives),
      requestId: _requestId,
    );
    if (!mounted) return;
    setState(() => _isSending = false);
    if (duel != null) {
      // Back leads to the opponents, not to sending it again.
      context.pushReplacementNamed(
        'penaltyDuel',
        pathParameters: {'duelId': duel.id},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(penaltyOpponentsProvider);
    final friend = state.valueOrNull?.friends
        .where((friend) => friend.profile.id == widget.friendId)
        .firstOrNull
        ?.profile;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          friend == null
              ? loc.penalty_title
              : loc.penalty_pre_title(friend.nickname),
        ),
      ),
      body: friend != null
          ? _body(loc, friend)
          : state.isLoading && !state.hasValue
          ? const Center(child: CircularProgressIndicator())
          : state.hasError && !state.hasValue
          ? MessageView.error(
              onRetry: () => ref.invalidate(penaltyOpponentsProvider),
            )
          : MessageView(text: loc.challenges_error_not_friends),
    );
  }

  Widget _body(AppLocalizations loc, FriendProfile friend) {
    final textTheme = Theme.of(context).textTheme;
    final me =
        ref.watch(profileProvider(null)).valueOrNull?.profile ??
        const FriendProfile(id: '', nickname: '');
    final chosen = _chosen;
    final isFull = chosen.length == PenaltyDuel.kicksPerSide;
    return ListView(
      children: [
        PenaltyScene(
          me: me,
          opponent: friend,
          isMine: !_isDiving,
          role: _isDiving ? loc.penalty_pre_dives : loc.penalty_pre_shots,
          onChosen: isFull
              ? null
              : (direction) => setState(() => chosen.add(direction)),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: PenaltyScene.maxWidth),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _isDiving
                          ? loc.penalty_pre_dives_count(chosen.length)
                          : loc.penalty_pre_shots_count(chosen.length),
                      style: textTheme.titleLarge,
                    ),
                  ),
                  _Slots(chosen),
                  if (isFull) ...[
                    FilledButton(
                      onPressed: _isSending
                          ? null
                          : _isDiving
                          ? () => _send(friend)
                          : () => setState(() => _isDiving = true),
                      child: Text(
                        _isDiving ? loc.penalty_send : loc.penalty_pre_next,
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _isSending
                          ? null
                          : () => setState(chosen.clear),
                      child: Text(loc.penalty_pre_redo),
                    ),
                  ] else
                    Text(
                      _isDiving
                          ? loc.penalty_pre_dives_hint(friend.nickname)
                          : loc.penalty_pre_shots_hint(friend.nickname),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Slots extends StatelessWidget {
  const _Slots(this.chosen);

  final List<PenaltyDirection> chosen;

  static const _icons = {
    PenaltyDirection.left: Icons.arrow_back,
    PenaltyDirection.middle: Icons.arrow_upward,
    PenaltyDirection.right: Icons.arrow_forward,
  };

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final palette = skin.palette;
    return Row(
      spacing: 8,
      children: [
        for (var i = 0; i < PenaltyDuel.kicksPerSide; i++)
          Expanded(
            child: AspectRatio(
              aspectRatio: 1.2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: i < chosen.length ? palette.primary : palette.raised,
                  borderRadius: skin.controlRadius,
                  border: Border.all(color: palette.line, width: 1.5),
                ),
                child: Center(
                  child: i < chosen.length
                      ? Icon(
                          _icons[chosen[i]],
                          color: palette.onPrimary,
                          semanticLabel: loc.penalty_direction(chosen[i].name),
                        )
                      : Text(
                          '${i + 1}',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: palette.muted),
                        ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
