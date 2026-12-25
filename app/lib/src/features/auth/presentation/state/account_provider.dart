import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';

import '../../data/account_repository.dart';

/// Null when the build has no Supabase configuration.
final accountRepositoryProvider = Provider<AccountRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabaseAccountRepository(client);
});
