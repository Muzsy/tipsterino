import 'package:tipsterino/src/features/events/domain/user_event.dart';

enum EventsFilter { all, credits, tickets, social, system }

extension EventsFilterMatch on EventsFilter {
  /// Whether messages and friend requests are shown, which are not events.
  bool get showsPeople =>
      this == EventsFilter.all || this == EventsFilter.social;

  bool matches(UserEvent event) {
    if (!event.isKnown) return false;
    switch (this) {
      case EventsFilter.all:
        return true;
      case EventsFilter.credits:
        return event.type == 'tippcoin_credit' ||
            event.type == 'tippcoin_debit';
      case EventsFilter.tickets:
        return event.isTicketSettled;
      case EventsFilter.social:
        return event.type == 'challenge' ||
            event.type == 'penalty' ||
            event.type == 'more_less' ||
            event.type == 'football_quiz' ||
            event.type == 'card_battle' ||
            event.isTeam;
      case EventsFilter.system:
        return event.type == 'new_player';
    }
  }
}
