import 'package:tipsterino/src/features/events/domain/user_event.dart';

UserEvent testEvent(
  String id, {
  required String type,
  String? code,
  Map<String, dynamic>? payload,
  DateTime? createdAt,
}) => UserEvent(
  id: id,
  type: type,
  code: code,
  amount: null,
  payload: payload,
  createdAt: createdAt ?? DateTime.utc(2030),
  readAt: null,
);
