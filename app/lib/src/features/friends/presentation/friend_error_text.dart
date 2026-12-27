import 'package:tipsterino/l10n/app_localizations.dart';

import '../domain/friend_operation_exception.dart';

extension FriendErrorText on AppLocalizations {
  /// Text for an error of a friend operation, of any type.
  String friendError(Object error) => switch (error) {
    FriendOperationException(code: 'self_friendship') => friends_error_self,
    FriendOperationException(code: 'already_friends') =>
      friends_error_already_friends,
    FriendOperationException(code: 'request_exists') =>
      friends_error_request_exists,
    FriendOperationException(code: 'incoming_exists') =>
      friends_error_incoming_exists,
    FriendOperationException(code: 'request_missing') =>
      friends_error_request_missing,
    FriendOperationException(code: 'not_pending') => friends_error_not_pending,
    FriendOperationException(code: 'friendship_not_found') =>
      friends_error_not_found,
    FriendOperationException(code: 'search_limited') =>
      friends_error_search_limited,
    _ => friends_error_generic,
  };
}
