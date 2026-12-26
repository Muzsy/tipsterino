import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/user_events_provider.dart';
import '../../domain/user_event.dart';

/// Marks the events as read whose subject is on the screen in [child],
/// wherever the user opened it from.
class ReadsEvents extends ConsumerStatefulWidget {
  const ReadsEvents({super.key, required this.isShown, required this.child});

  /// Whether the event is about what is on the screen.
  final bool Function(UserEvent event) isShown;
  final Widget child;

  @override
  ConsumerState<ReadsEvents> createState() => _ReadsEventsState();
}

class _ReadsEventsState extends ConsumerState<ReadsEvents> {
  /// Tried once each, so a failure cannot repeat itself endlessly.
  final _tried = <String>{};

  @override
  void initState() {
    super.initState();
    ref.listenManual(unreadEventsProvider, (_, next) {
      if (!next.isLoading) _markRead(next.valueOrNull ?? const []);
    }, fireImmediately: true);
  }

  Future<void> _markRead(List<UserEvent> events) async {
    final repository = ref.read(userEventsRepositoryProvider);
    if (repository == null) return;
    final ids = [
      for (final event in events)
        if (widget.isShown(event) && _tried.add(event.id)) event.id,
    ];
    if (ids.isEmpty) return;
    // The user may leave the screen before the answer.
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await Future.wait([for (final id in ids) repository.markRead(id: id)]);
    } catch (error) {
      // They stay unread until the screen is opened again.
      debugPrint('Marking the events as read failed: $error');
    }
    container.invalidate(unreadEventsProvider);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
