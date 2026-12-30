import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/team_chat_repository.dart';
import '../../data/teams_repository.dart';
import '../../domain/team.dart';
import '../../domain/team_challenge.dart';
import '../../domain/team_invitation.dart';
import '../../domain/team_match.dart';
import '../../domain/team_message.dart';

/// Whether teams are switched on, on the server. Nothing of them is on screen
/// until then.
final teamsEnabledProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(currentUserIdProvider) != null &&
      ref.watch(appSettingsProvider).valueOrNull?['teams_enabled'] == 1,
);

/// Null when Supabase is not configured or nobody is signed in.
final teamsRepositoryProvider = Provider<TeamsRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseTeamsRepository(client, userId);
});

/// Null while teams are switched off: the server refuses every call then.
Future<TeamsRepository?> _enabledRepository(Ref ref) async {
  final repository = ref.watch(teamsRepositoryProvider);
  if (repository == null) return null;
  final settings = await ref.watch(appSettingsProvider.future);
  return settings?['teams_enabled'] == 1 ? repository : null;
}

/// Null without a team.
final teamProvider = FutureProvider.autoDispose<Team?>((ref) async {
  final repository = await _enabledRepository(ref);
  return repository?.fetchTeam();
});

/// The latest weekly match of the user's team.
final teamMatchProvider = FutureProvider.autoDispose<TeamMatch?>((ref) async {
  ref.keepBetweenPages();
  final repository = await _enabledRepository(ref);
  return repository?.fetchMatch();
});

/// The weekly matches of the user's team that are over, the latest first.
final pastTeamMatchesProvider =
    FutureProvider.autoDispose<List<TeamMatchScore>>((ref) async {
      final repository = await _enabledRepository(ref);
      return await repository?.fetchPastMatches() ?? const [];
    });

/// Whether a team can choose its next opponent.
final teamChallengesEnabledProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(teamsEnabledProvider) &&
      ref.watch(appSettingsProvider).valueOrNull?['team_challenges_enabled'] ==
          1,
);

/// Null without a team, and while choosing an opponent is switched off.
final teamChallengesProvider = FutureProvider.autoDispose<TeamChallenges?>((
  ref,
) async {
  ref.keepBetweenPages();
  if (!ref.watch(teamChallengesEnabledProvider)) return null;
  return ref.watch(teamsRepositoryProvider)?.fetchChallenges();
});

/// The teams that the user's team can challenge, and those it did.
final challengeableTeamsProvider =
    FutureProvider.autoDispose<List<ChallengeableTeam>>((ref) async {
      if (!ref.watch(teamChallengesEnabledProvider)) return const [];
      return await ref
              .watch(teamsRepositoryProvider)
              ?.fetchChallengeableTeams() ??
          const [];
    });

/// Null when Supabase is not configured or nobody is signed in.
final teamChatRepositoryProvider = Provider<TeamChatRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseTeamChatRepository(client);
});

/// Stays the same while the team is loaded again, so the chat keeps running.
final _teamIdProvider = Provider.autoDispose<String?>(
  (ref) => ref.watch(teamProvider).valueOrNull?.id,
);

/// The latest entries of the team chat, newest first, kept up to date.
final teamChatProvider = StreamProvider.autoDispose<List<TeamChatEntry>>((ref) {
  final teamId = ref.watch(_teamIdProvider);
  final repository = ref.watch(teamChatRepositoryProvider);
  if (teamId == null || repository == null) return const Stream.empty();
  return repository.watchLatest(teamId);
});

/// Number of unread messages in the team chat, kept up to date.
///
/// It is watched as long as the app is open, and the chat also gets an entry when
/// somebody joins or leaves and when the match changes. So whatever arrives, the
/// team and its match are loaded again too.
final unreadTeamMessagesProvider = StreamProvider.autoDispose<int>((ref) {
  final teamId = ref.watch(_teamIdProvider);
  final repository = ref.watch(teamChatRepositoryProvider);
  if (teamId != null && repository != null) {
    var isFirst = true;
    return repository.watchUnread(teamId).map((count) {
      if (!isFirst) {
        ref
          ..invalidate(teamProvider)
          ..invalidate(teamMatchProvider)
          ..invalidate(teamChallengesProvider)
          ..invalidate(challengeableTeamsProvider);
      }
      isFirst = false;
      return count;
    });
  }
  // Not 0 before the team is known: the old messages would look like new ones.
  return ref.watch(teamProvider.select((team) => team.hasValue))
      ? Stream.value(0)
      : const Stream.empty();
});

/// The teams the user is invited to, kept up to date. Empty while teams are
/// switched off.
final teamInvitationsProvider =
    StreamProvider.autoDispose<List<TeamInvitation>>((ref) {
      final repository = ref.watch(teamsRepositoryProvider);
      if (repository == null) return Stream.value(const []);
      // Not empty before the settings are known: the old invitations would look
      // like new ones.
      if (!ref.watch(appSettingsProvider.select((it) => it.hasValue))) {
        return const Stream.empty();
      }
      if (!ref.watch(teamsEnabledProvider)) return Stream.value(const []);
      return repository.watchInvitations();
    });

/// Whom the user can invite: the friends for an empty text, otherwise the
/// players whose username contains it.
final teamInviteesProvider = FutureProvider.autoDispose
    .family<List<TeamInvitee>, String>((ref, search) async {
      final repository = await _enabledRepository(ref);
      if (repository == null) return const [];
      return repository.fetchInvitees(search: search.isEmpty ? null : search);
    });

final teamInviteCodeProvider = FutureProvider.autoDispose<String>((ref) async {
  final repository = await _enabledRepository(ref);
  if (repository == null) throw StateError('Teams are not available');
  return repository.fetchInviteCode();
});
