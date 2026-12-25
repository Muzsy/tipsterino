import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';

import '../../data/password_reset_repository.dart';

/// Null when the build has no Supabase configuration.
final passwordResetRepositoryProvider = Provider<PasswordResetRepository?>((
  ref,
) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabasePasswordResetRepository(client.auth);
});

/// Seconds before the link can be requested again. A new request makes the
/// previous link useless, and the server refuses requests within a minute.
final passwordResetCooldownProvider = Provider<int>((_) => 60);

/// Opens the link once and keeps the result while the screen is shown.
final passwordResetLinkProvider = FutureProvider.autoDispose.family<void, Uri>((
  ref,
  link,
) async {
  final repository = ref.watch(passwordResetRepositoryProvider);
  if (repository == null) {
    throw const PasswordResetException(PasswordResetFailure.other);
  }
  await repository.openLink(link);
});
