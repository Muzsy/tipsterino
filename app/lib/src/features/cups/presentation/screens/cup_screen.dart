import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/reads_events.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/invites/presentation/state/invites_providers.dart';
import 'package:tipsterino/src/features/membership/membership.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/teams/presentation/widgets/ask_dialogs.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/cup.dart';
import '../cup_labels.dart';
import '../state/cups_providers.dart';
import '../widgets/cup_answer.dart';
import '../widgets/cup_stage.dart';
import '../widgets/start_cup_label.dart';

/// One cup from the invitation to the winner's name on the trophy.
class CupScreen extends ConsumerStatefulWidget {
  const CupScreen({super.key, required this.cupId});

  final String cupId;

  @override
  ConsumerState<CupScreen> createState() => _CupScreenState();
}

class _CupScreenState extends ConsumerState<CupScreen> {
  bool _isBusy = false;

  void _show(String message) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));

  void _back() => context.canPop() ? context.pop() : context.goNamed('cups');

  Future<void> _leave(Cup cup) async {
    final loc = AppLocalizations.of(context)!;
    final callsOff = cup.isOrganiser && cup.isJoinable;
    final isSure = await askToConfirm(
      context,
      question: callsOff ? loc.cups_call_off_question : loc.cups_leave_question,
      action: callsOff ? loc.cups_call_off : loc.cups_leave,
    );
    if (!isSure || !mounted) return;
    setState(() => _isBusy = true);
    try {
      await ref.read(cupsRepositoryProvider)!.leave(cup.id);
      if (!mounted) return;
      ref.invalidate(cupsProvider);
      _back();
    } catch (error) {
      debugPrint('Leaving the cup failed: $error');
      if (!mounted) return;
      setState(() => _isBusy = false);
      _show(loc.unknown_error_try_again);
    }
  }

  Future<void> _repeat(Cup cup) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isBusy = true);
    String? message;
    try {
      final (cup: next, :refusal) = await ref
          .read(cupsRepositoryProvider)!
          .repeat(cup.id);
      if (!mounted) return;
      if (next != null) {
        ref.invalidate(cupsProvider);
        context.pushReplacementNamed('cup', pathParameters: {'cupId': next.id});
        return;
      }
      message = loc.cupRefusal(refusal);
    } catch (error) {
      debugPrint('Starting the next cup failed: $error');
      message = loc.unknown_error_try_again;
    }
    if (!mounted) return;
    setState(() => _isBusy = false);
    _show(message);
  }

  Future<void> _share(Cup cup) async {
    final loc = AppLocalizations.of(context)!;
    final winners = loc.cupNames(cup.winners);
    try {
      await ref.read(shareTextProvider)(
        loc.cups_share(cup.name, winners, loc.odds(cup.winners.first.points)),
      );
    } catch (error) {
      // Not every browser can share.
      debugPrint('Sharing the cup failed: $error');
      if (mounted) _show(loc.unknown_error_try_again);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(cupsProvider);
    final cup = state.valueOrNull
        ?.where((cup) => cup.id == widget.cupId)
        .firstOrNull;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    return ReadsEvents(
      isShown: (event) => event.cupId == widget.cupId,
      child: Scaffold(
        appBar: AppBar(
          title: Text(cup?.name ?? loc.cups_one),
          actions: [
            if (cup != null && cup.hasJoined && !cup.isFinished)
              PopupMenuButton<void>(
                enabled: !_isBusy,
                itemBuilder: (_) => [
                  PopupMenuItem(
                    onTap: () => _leave(cup),
                    child: Text(
                      cup.isOrganiser && cup.isJoinable
                          ? loc.cups_call_off
                          : loc.cups_leave,
                    ),
                  ),
                ],
              ),
          ],
        ),
        body: cup != null
            ? RefreshIndicator(
                onRefresh: () => ref
                    .refresh(cupsProvider.future)
                    .then((_) {}, onError: (_) {}),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    _stage(loc, cup, now),
                    const SizedBox(height: 16),
                    if (!cup.hasJoined) ...[
                      CupAnswer(cup, onDeclined: _back),
                      const SizedBox(height: 8),
                      Text(loc.cups_free, textAlign: TextAlign.center),
                    ] else
                      ..._actions(loc, cup, now),
                    ..._players(loc, cup),
                    if (cup.hasJoined) ..._rounds(loc, cup, now),
                    if (cup.history.isNotEmpty) ..._history(loc, cup),
                    const SizedBox(height: 16),
                    Text(
                      '${loc.cups_rules} '
                      '${cup.rhythm == CupRhythm.day ? loc.cups_rules_day : loc.cups_rules_week}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              )
            : state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : state.hasError
            ? MessageView.error(
                text: loc.cups_load_error,
                onRetry: () => ref.invalidate(cupsProvider),
              )
            : MessageView(text: loc.cups_not_found),
      ),
    );
  }

  Widget _stage(AppLocalizations loc, Cup cup, DateTime now) {
    final winners = cup.winners;
    return CupStage(
      trophy: cup.trophy,
      engraving: winners.isEmpty ? cup.name : loc.cupNames(winners),
      isWon: winners.isNotEmpty,
      winners: [for (final winner in winners) ?winner.profile],
      children: [
        Builder(
          builder: (context) => Column(
            spacing: 8,
            children: [
              Text(
                cup.edition > 1
                    ? loc.cups_edition(cup.name, cup.edition)
                    : cup.name,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (!cup.hasJoined)
                Text(
                  loc.cups_invitation(
                    cup.organiser?.nickname ?? loc.teams_hidden_member,
                  ),
                  textAlign: TextAlign.center,
                ),
              Text(
                cup.hasJoined ? loc.cupStatus(cup, now) : loc.cupPlan(cup),
                textAlign: TextAlign.center,
                style: cup.hasJoined
                    ? Theme.of(context).textTheme.titleSmall
                    : null,
              ),
              if (winners.isNotEmpty)
                Text(
                  loc.cups_points(loc.odds(winners.first.points)),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppSkin.of(context).palette.heroFigure,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _actions(AppLocalizations loc, Cup cup, DateTime now) {
    final open = cup.openRoundsAt(now).toList();
    return [
      for (final round in open)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: round.hasTipped
              ? OutlinedButton(
                  onPressed: () => _openRound(cup, round),
                  child: Text(
                    open.length > 1
                        ? '${loc.cupRound(cup, round.number)}: ${loc.teams_change_tips}'
                        : loc.teams_change_tips,
                  ),
                )
              : FilledButton(
                  onPressed: () => _openRound(cup, round),
                  child: Text(
                    open.length > 1
                        ? '${loc.cupRound(cup, round.number)}: ${loc.teams_tip}'
                        : loc.teams_tip,
                  ),
                ),
        ),
      if (cup.isOrganiser && cup.isJoinable && !cup.isFinished)
        cup.missingPlayers > 0
            ? FilledButton.icon(
                onPressed: () => _openInvite(cup),
                icon: const Icon(Icons.person_add_alt),
                label: Text(loc.cups_invite),
              )
            : OutlinedButton.icon(
                onPressed: () => _openInvite(cup),
                icon: const Icon(Icons.person_add_alt),
                label: Text(loc.cups_invite),
              ),
      if (cup.isFinished && cup.isOrganiser && !cup.hasNext)
        FilledButton(
          onPressed: _isBusy
              ? null
              : ref.watch(canJoinProvider)
              ? () => context.pushNamed('membership')
              : () => _repeat(cup),
          child: StartCupLabel(loc.cups_repeat),
        ),
      if (cup.winners.isNotEmpty) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _share(cup),
          icon: const Icon(Icons.share),
          label: Text(loc.cups_share_button),
        ),
      ],
    ];
  }

  void _openInvite(Cup cup) =>
      context.pushNamed('cupInvite', pathParameters: {'cupId': cup.id});

  void _openRound(Cup cup, CupRound round) => context.pushNamed(
    'cupRound',
    pathParameters: {'cupId': cup.id, 'roundId': round.id},
  );

  List<Widget> _players(AppLocalizations loc, Cup cup) {
    final hasPoints = cup.rounds.any((round) => round.points != null);
    return [
      SectionTitle(
        hasPoints ? loc.cups_table : loc.cups_players(cup.players.length),
      ),
      for (final player in cup.players)
        _PlayerRow(
          player: player,
          listedIds: [for (final player in cup.players) ?player.profile?.id],
          hasPoints: hasPoints,
        ),
      for (final profile in cup.invited)
        if (cup.isJoinable && !cup.isFinished)
          ListTile(
            leading: ProfileAvatar(profile: profile),
            title: Text(profile.nickname),
            subtitle: Text(loc.teams_invite_invited),
          ),
    ];
  }

  List<Widget> _rounds(AppLocalizations loc, Cup cup, DateTime now) {
    if (cup.rounds.isEmpty) return const [];
    return [
      SectionTitle(loc.cups_my_rounds),
      for (final round in cup.rounds.reversed)
        ListTile(
          title: Text(loc.cupRound(cup, round.number)),
          subtitle: round.isDropped
              ? Text(loc.cups_dropped)
              : round.hasTipped
              ? null
              : Text(round.isOpenAt(now) ? loc.play_waiting : loc.cups_missed),
          trailing: Text(
            round.points == null ? '–' : loc.odds(round.points!),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              decoration: round.isDropped ? TextDecoration.lineThrough : null,
            ),
          ),
          onTap: () => _openRound(cup, round),
        ),
    ];
  }

  List<Widget> _history(AppLocalizations loc, Cup cup) => [
    SectionTitle(loc.cups_history),
    for (final (:edition, :winners) in cup.history)
      ListTile(
        leading: const Icon(Icons.emoji_events_outlined),
        title: Text(
          winners.isEmpty ? loc.cups_status_no_winner : winners.join(', '),
        ),
        subtitle: Text(loc.cups_edition_number(edition)),
      ),
  ];
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.player,
    required this.listedIds,
    required this.hasPoints,
  });

  final CupPlayer player;
  final List<String> listedIds;
  final bool hasPoints;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    final name = player.profile?.nickname ?? loc.teams_hidden_member;
    return ListTile(
      tileColor: player.isMe ? skin.palette.tint : null,
      shape: RoundedRectangleBorder(borderRadius: skin.controlRadius),
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (hasPoints) Text('${player.place}.', style: textTheme.titleMedium),
          PlayerPicture(profile: player.profile, listedIds: listedIds),
        ],
      ),
      title: Text(player.isMe ? loc.teams_me(name) : name),
      subtitle: hasPoints ? Text(loc.teams_player_hits(player.hits)) : null,
      trailing: hasPoints
          ? Text(loc.odds(player.points), style: textTheme.titleMedium)
          : null,
    );
  }
}
