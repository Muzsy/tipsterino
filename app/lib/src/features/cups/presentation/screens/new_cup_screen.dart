import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/domain/bet_slip.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/membership/membership.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/cup.dart';
import '../cup_labels.dart';
import '../state/cups_providers.dart';
import '../widgets/trophy_picture.dart';

/// Organising a cup: name, trophy, rhythm, length and whom to invite.
class NewCupScreen extends ConsumerStatefulWidget {
  const NewCupScreen({super.key});

  @override
  ConsumerState<NewCupScreen> createState() => _NewCupScreenState();
}

class _NewCupScreenState extends ConsumerState<NewCupScreen> {
  // The limits of the server.
  static const _minLength = 3;
  static const _maxLength = 30;

  final _requestId = newRequestId();
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  final _scroll = ScrollController();
  CupTrophy _trophy = CupTrophy.classic;
  CupRhythm _rhythm = CupRhythm.week;
  int _length = _defaultLength(CupRhythm.week);
  final _friends = <String>{};
  bool _isTooShort = false;
  bool _showsBetaPerk = false;
  bool _isSending = false;

  /// The middle one.
  static int _defaultLength(CupRhythm rhythm) => rhythm.lengths[1];

  @override
  void initState() {
    super.initState();
    _takeBetaPerkNotice();
  }

  Future<void> _takeBetaPerkNotice() async {
    try {
      final isDue = await ref
          .read(cupsRepositoryProvider)
          ?.takeBetaPerkNotice();
      if (mounted && isDue == true) setState(() => _showsBetaPerk = true);
    } catch (error) {
      debugPrint('Asking for the notice of the beta failed: $error');
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    setState(() => _isTooShort = name.length < _minLength);
    if (_isTooShort) {
      // The field is far above the button, on a phone out of sight.
      await _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
      if (mounted) _nameFocus.requestFocus();
      return;
    }
    final loc = AppLocalizations.of(context)!;
    final repository = ref.read(cupsRepositoryProvider)!;
    setState(() => _isSending = true);
    String message;
    try {
      final (:cup, :refusal) = await repository.create(
        requestId: _requestId,
        name: name,
        trophy: _trophy,
        rhythm: _rhythm,
        length: _length,
      );
      if (cup != null) {
        // The cup exists from here on. Whoever was left out can be invited there.
        await Future.wait([
          for (final friend in _friends) repository.invite(cup.id, friend),
        ]).then<void>(
          (_) {},
          onError: (Object error) =>
              debugPrint('Inviting into the cup failed: $error'),
        );
        if (!mounted) return;
        ref.invalidate(cupsProvider);
        context.pushReplacementNamed('cup', pathParameters: {'cupId': cup.id});
        return;
      }
      message = loc.cupRefusal(refusal);
    } catch (error) {
      debugPrint('Creating the cup failed: $error');
      message = loc.unknown_error_try_again;
    }
    if (!mounted) return;
    setState(() => _isSending = false);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    if (ref.watch(canJoinProvider)) {
      return Scaffold(
        appBar: AppBar(title: Text(loc.cups_new)),
        body: MessageView(
          text: loc.cups_members_only,
          actionLabel: loc.membership_open,
          onAction: () => context.pushNamed('membership'),
        ),
      );
    }
    final settings = ref.watch(appSettingsProvider).valueOrNull;
    final matches =
        settings?[_rhythm == CupRhythm.day
            ? 'cup_day_matches'
            : 'cup_week_matches'];
    final knownFriends = ref.watch(acceptedFriendsProvider).valueOrNull;
    final friends = knownFriends ?? const [];
    final hasNoFriends = knownFriends != null && knownFriends.isEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(loc.cups_new)),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        children: [
          if (_showsBetaPerk) const _BetaPerkNotice(),
          TextField(
            controller: _name,
            focusNode: _nameFocus,
            maxLength: _maxLength,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: loc.cups_name,
              errorText: _isTooShort ? loc.teams_error_name : null,
              border: const OutlineInputBorder(),
            ),
          ),
          SectionTitle(loc.cups_pick_trophy),
          Row(
            spacing: 8,
            children: [
              for (final trophy in CupTrophy.values)
                Expanded(child: _trophyButton(loc, trophy)),
            ],
          ),
          SectionTitle(loc.cups_pick_rhythm),
          SegmentedButton<CupRhythm>(
            segments: [
              ButtonSegment(
                value: CupRhythm.week,
                label: Text(loc.cups_rhythm_week),
              ),
              ButtonSegment(
                value: CupRhythm.day,
                label: Text(loc.cups_rhythm_day),
              ),
            ],
            selected: {_rhythm},
            onSelectionChanged: (selection) => setState(() {
              _rhythm = selection.first;
              _length = _defaultLength(_rhythm);
            }),
          ),
          if (matches != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _rhythm == CupRhythm.day
                    ? loc.cups_rhythm_day_hint(matches)
                    : loc.cups_rhythm_week_hint(matches),
              ),
            ),
          SectionTitle(loc.cups_pick_length),
          SegmentedButton<int>(
            segments: [
              for (final length in _rhythm.lengths)
                ButtonSegment(
                  value: length,
                  label: Text(loc.cupLength(_rhythm, length)),
                ),
            ],
            selected: {_length},
            onSelectionChanged: (selection) =>
                setState(() => _length = selection.first),
          ),
          SectionTitle(loc.cups_pick_friends),
          if (friends.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final friend in friends)
                  FilterChip(
                    avatar: ProfileAvatar(profile: friend.profile, radius: 12),
                    label: Text(friend.profile.nickname),
                    selected: _friends.contains(friend.otherUserId),
                    onSelected: (isSelected) => setState(
                      () => isSelected
                          ? _friends.add(friend.otherUserId)
                          : _friends.remove(friend.otherUserId),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 8),
          Text(hasNoFriends ? loc.cups_no_friends_yet : loc.cups_invite_later),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isSending ? null : _create,
            child: Text(loc.cups_create),
          ),
        ],
      ),
    );
  }

  Widget _trophyButton(AppLocalizations loc, CupTrophy trophy) {
    final skin = AppSkin.of(context);
    final isSelected = trophy == _trophy;
    return Semantics(
      button: true,
      selected: isSelected,
      label: loc.cups_trophy(trophy.name),
      child: InkWell(
        borderRadius: skin.controlRadius,
        onTap: () => setState(() => _trophy = trophy),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isSelected ? skin.palette.tint : skin.palette.card,
            borderRadius: skin.controlRadius,
            border: Border.all(
              color: isSelected
                  ? skin.palette.primary
                  : skin.palette.cardBorder,
              width: 2,
            ),
          ),
          child: TrophyPicture(trophy, height: 80),
        ),
      ),
    );
  }
}

/// Seen once: what is free in the beta will belong to the membership.
class _BetaPerkNotice extends StatelessWidget {
  const _BetaPerkNotice();

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: skin.palette.tint,
          borderRadius: skin.controlRadius,
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 12,
            children: [
              const Icon(Icons.card_giftcard, size: 20),
              Expanded(
                child: Text(
                  AppLocalizations.of(context)!.cups_beta_perk,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
