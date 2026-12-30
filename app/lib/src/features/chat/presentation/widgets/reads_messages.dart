import 'package:flutter/material.dart';

/// A chat whose messages count as read only while the user can see them: not
/// under another page, in a hidden browser tab or on a locked phone. The other
/// side is told that they were read.
mixin ReadsMessages<T extends StatefulWidget> on State<T> {
  late final AppLifecycleListener _lifecycle;
  bool _isCovered = false;

  /// Whether the messages are in front of the user.
  bool get isSeen =>
      mounted &&
      !_isCovered &&
      switch (WidgetsBinding.instance.lifecycleState) {
        // A window that is only not in focus can still be seen.
        null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
        _ => false,
      };

  /// Marks what is there as read. Called when the user comes back to it.
  void readMessages();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onShow: _return);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasCovered = _isCovered;
    _isCovered = !(ModalRoute.of(context)?.isCurrent ?? true);
    if (wasCovered && !_isCovered) _return();
  }

  // Nothing can change while the page is being built, and the state of the app
  // is set only after the listeners were called.
  void _return() => WidgetsBinding.instance
    ..addPostFrameCallback((_) {
      if (isSeen) readMessages();
    })
    ..scheduleFrame();

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }
}
