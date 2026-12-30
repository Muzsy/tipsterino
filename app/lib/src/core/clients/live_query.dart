import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

var _channelCount = 0;

/// Emits what [fetch] gives: at the start, after every change of the rows of
/// [table] with [userId] in one of the [userColumns], and after every reconnect, because
/// changes in between are not sent again.
///
/// The Realtime client gives up for good when the server ends or refuses a
/// subscription, for example because the token expired while the computer was
/// asleep. So every [checkEvery] a missing one is replaced, and [fetch] runs
/// without it. With [refreshEvery] it runs regularly in any case, for a screen
/// where a missed change would be noticed.
Stream<T> watchUserRows<T>(
  SupabaseClient client, {
  required String table,
  required List<String> userColumns,
  required String userId,
  required Future<T> Function() fetch,
  Duration? refreshEvery,
  Duration checkEvery = const Duration(seconds: 10),
}) {
  late final StreamController<T> controller;
  late RealtimeChannel channel;
  late final List<Timer> timers;
  var isSubscribed = false;
  var isFetching = false;
  var isStale = false;

  // One at a time, so that a slow answer never replaces a newer one and many
  // changes at once cost only one more query.
  Future<void> emit() async {
    isStale = true;
    if (isFetching) return;
    isFetching = true;
    while (isStale && !controller.isClosed) {
      isStale = false;
      try {
        final value = await fetch();
        if (!controller.isClosed) controller.add(value);
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }
    isFetching = false;
  }

  void subscribe() {
    // Its own name: a channel closes the earlier one with the same name.
    final current = client.channel('${table}_of_user_${_channelCount++}');
    channel = current;
    for (final column in userColumns) {
      current.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: column,
          value: userId,
        ),
        callback: (_) => unawaited(emit()),
      );
    }
    current.subscribe((status, _) {
      // A replaced one still tells that it was closed.
      if (current != channel) return;
      isSubscribed = status == RealtimeSubscribeStatus.subscribed;
      if (isSubscribed) unawaited(emit());
    });
  }

  void check() {
    if (isSubscribed) return;
    unawaited(emit());
    // Without a connection the client itself keeps trying to connect.
    if (!client.realtime.isConnected) return;
    final broken = channel;
    subscribe();
    unawaited(client.removeChannel(broken));
  }

  controller = StreamController(
    onListen: () {
      unawaited(emit());
      subscribe();
      timers = [
        Timer.periodic(checkEvery, (_) => check()),
        if (refreshEvery != null)
          Timer.periodic(refreshEvery, (_) => unawaited(emit())),
      ];
    },
    onCancel: () async {
      for (final timer in timers) {
        timer.cancel();
      }
      await client.removeChannel(channel);
      await controller.close();
    },
  );
  return controller.stream;
}
