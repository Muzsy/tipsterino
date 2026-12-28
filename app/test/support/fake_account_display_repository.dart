import 'package:tipsterino/src/features/settings/data/account_display_repository.dart';

/// The account on the server, shared by the devices of a test.
class FakeAccountDisplayRepository implements AccountDisplayRepository {
  FakeAccountDisplayRepository({this.look, this.locale});

  String? look;
  String? locale;
  bool isOffline = false;

  /// Awaited before a fetch answers with what it had read.
  Future<void>? fetchDelay;

  @override
  Future<AccountDisplay> fetch() async {
    if (isOffline) throw StateError('offline');
    final account = (look: look, locale: locale);
    await fetchDelay;
    return account;
  }

  @override
  Future<void> save({String? look, String? locale}) async {
    if (isOffline) throw StateError('offline');
    this.look = look ?? this.look;
    this.locale = locale ?? this.locale;
  }
}
