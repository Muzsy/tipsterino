import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/config/app_links.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/teams/teams.dart';

import '../../data/invites_repository.dart';
import '../../domain/invite.dart';

/// Null when Supabase is not configured.
final invitesRepositoryProvider = Provider<InvitesRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabaseInvitesRepository(client);
});

/// The signed-in user's own code.
final inviteCodeProvider = FutureProvider.autoDispose<String>((ref) {
  ref.watch(currentUserIdProvider);
  final repository = ref.watch(invitesRepositoryProvider);
  if (repository == null) throw StateError('Supabase is not configured');
  return repository.fetchCode();
});

/// The invite behind a code, null for an unknown one.
final inviteProvider = FutureProvider.autoDispose.family<Invite?, String>((
  ref,
  code,
) {
  final repository = ref.watch(invitesRepositoryProvider);
  if (repository == null) throw StateError('Supabase is not configured');
  return repository.fetchInvite(code);
});

/// Code of the invite a guest opened. The registration sends it along.
final pendingInviteCodeProvider = StateProvider<String?>((_) => null);

/// Code of the invite the signed-in user registered with, on any device.
final signupInviteCodeProvider = Provider.autoDispose<String?>(
  (ref) =>
      ref
              .watch(supabaseConfigProvider)
              .client
              ?.auth
              .currentUser
              ?.userMetadata?['invite_code']
          as String?,
);

/// Where a new user starts after confirming the email address. The server has
/// put whoever came with a team link into the team by then. If it could not, for
/// example because the team is full, the page of the invite tells why.
final startPathProvider = Provider<Future<String> Function()>(
  (ref) => () async {
    final code = ref.read(signupInviteCodeProvider);
    final invites = ref.read(invitesRepositoryProvider);
    if (code == null || invites == null) return '/home';
    try {
      final invite = await invites.fetchInvite(code);
      if (invite?.cup != null) {
        final cups = await ref.read(cupsRepositoryProvider)?.fetchCups();
        final cup = cups?.where((cup) => cup.hasJoined).firstOrNull;
        return cup == null ? '/meghivo/$code' : '/cups/${cup.id}';
      }
      if (invite?.team == null) return '/home';
      final team = await ref.read(teamsRepositoryProvider)?.fetchTeam();
      return team == null ? '/meghivo/$code' : '/team';
    } catch (error) {
      debugPrint('Loading the invite of the registration failed: $error');
      return '/home';
    }
  },
);

/// Opens the share sheet of the phone or of the browser.
final shareTextProvider = Provider<Future<void> Function(String text)>(
  (_) =>
      (text) => SharePlus.instance.share(ShareParams(text: text)),
);

/// Address that opens an invite: on this website in a browser, on the public
/// one from the app.
String inviteLink(String code, {bool isWeb = kIsWeb, Uri? base}) =>
    (isWeb ? base ?? Uri.base : Uri.parse(AppLinks.site))
        .resolve('/meghivo/$code')
        .toString();
