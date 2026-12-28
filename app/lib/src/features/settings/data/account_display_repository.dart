import 'package:supabase_flutter/supabase_flutter.dart';

/// The names as they are on the server, null until the user chooses.
typedef AccountDisplay = ({String? look, String? locale});

/// The look and the language kept on the account of the signed-in user.
abstract class AccountDisplayRepository {
  Future<AccountDisplay> fetch();

  /// Null leaves the value as it is.
  Future<void> save({String? look, String? locale});
}

class SupabaseAccountDisplayRepository implements AccountDisplayRepository {
  const SupabaseAccountDisplayRepository(this._client, this._userId);

  final SupabaseClient _client;
  final String _userId;

  @override
  Future<AccountDisplay> fetch() async {
    final row = await _client
        .from('profiles')
        .select('display_look, display_locale')
        .eq('id', _userId)
        .single();
    return (
      look: row['display_look'] as String?,
      locale: row['display_locale'] as String?,
    );
  }

  @override
  Future<void> save({String? look, String? locale}) => _client
      .from('profiles')
      .update({'display_look': ?look, 'display_locale': ?locale})
      .eq('id', _userId);
}
