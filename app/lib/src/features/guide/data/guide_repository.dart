import 'package:supabase_flutter/supabase_flutter.dart';

abstract class GuideRepository {
  /// Whether the guide should start by itself for the user.
  Future<bool> isDue();

  /// The user finished it or skipped it.
  Future<void> markSeen();
}

class SupabaseGuideRepository implements GuideRepository {
  const SupabaseGuideRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<bool> isDue() => _client.rpc<bool>('is_guide_due');

  @override
  Future<void> markSeen() => _client.rpc<void>('mark_guide_seen');
}
