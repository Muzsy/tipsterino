import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/auth/auth.dart';

/// How long the data of a page that nobody looks at stays in memory.
const _keepFor = Duration(minutes: 5);

extension KeepBetweenPages on Ref {
  /// Keeps what was loaded while its page is closed, so that coming back shows
  /// it at once. It is still loaded again then, in the background, because it
  /// may have changed since. With [onReturn] that runs instead.
  ///
  /// Has to be called before the first `await`. Nothing is kept for the next
  /// user, nor after `ref.invalidate`, which is what an action of the user does.
  ///
  /// A provider that is kept must not watch another one of these: it would
  /// count as somebody looking at it, and the other would never load again.
  void keepBetweenPages({void Function()? onReturn}) {
    final link = keepAlive();
    Timer? timer;
    var isWatched = true;
    var isLeft = false;
    var isDisposed = false;
    onCancel(() {
      isWatched = false;
      timer?.cancel();
      timer = Timer(_keepFor, link.close);
      // Rebuilding a widget may stop and start watching at once. Loading again
      // for that would rebuild it again, without an end.
      scheduleMicrotask(() => isLeft = !isWatched);
    });
    onResume(() {
      isWatched = true;
      timer?.cancel();
      if (!isLeft) return;
      isLeft = false;
      // A page asks for its data while it is being built, and nothing can
      // change during that.
      scheduleMicrotask(() {
        if (!isDisposed) (onReturn ?? invalidateSelf)();
      });
    });
    onDispose(() {
      isDisposed = true;
      timer?.cancel();
    });
    listen(currentUserIdProvider, (_, _) => link.close());
  }
}
