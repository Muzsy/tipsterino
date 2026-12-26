import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

var _channelCount = 0;

/// Emits what [fetch] gives: at the start, after every change of the rows of
/// [table] whose [userColumn] is [userId], and after every reconnect, because
/// changes in between are not sent again.
Stream<T> watchUserRows<T>(
  SupabaseClient client, {
  required String table,
  required String userColumn,
  required String userId,
  required Future<T> Function() fetch,
}) {
  late final StreamController<T> controller;
  late final RealtimeChannel channel;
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

  controller = StreamController(
    onListen: () {
      unawaited(emit());
      channel = client
          // Its own name: a channel closes the earlier one with the same name.
          .channel('${table}_of_user_${_channelCount++}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: userColumn,
              value: userId,
            ),
            callback: (_) => unawaited(emit()),
          )
          .subscribe((status, _) {
            if (status == RealtimeSubscribeStatus.subscribed) {
              unawaited(emit());
            }
          });
    },
    onCancel: () async {
      await client.removeChannel(channel);
      await controller.close();
    },
  );
  return controller.stream;
}
