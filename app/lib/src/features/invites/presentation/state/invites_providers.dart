import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/config/app_links.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

import '../../data/invites_repository.dart';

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

/// Who sent an invite, null for an unknown code.
final inviterProvider = FutureProvider.autoDispose
    .family<FriendProfile?, String>((ref, code) {
      final repository = ref.watch(invitesRepositoryProvider);
      if (repository == null) throw StateError('Supabase is not configured');
      return repository.fetchInviter(code);
    });

/// Code of the invite a guest opened. The registration sends it along.
final pendingInviteCodeProvider = StateProvider<String?>((_) => null);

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
