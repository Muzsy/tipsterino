import 'package:tipsterino/src/features/events/domain/user_event.dart';

enum EventsFilter { all, credits, tickets, social, system }

extension EventsFilterMatch on EventsFilter {
  bool matches(UserEvent event) {
    switch (this) {
      case EventsFilter.all:
        return true;
      case EventsFilter.credits:
        return event.type == 'tippcoin_credit' ||
            event.type == 'tippcoin_debit';
      case EventsFilter.tickets:
        return event.isTicketSettled;
      case EventsFilter.social:
      case EventsFilter.system:
        return false;
    }
  }
}
