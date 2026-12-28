/// An adjustable amount, limit or switch of the server.
class ServerSetting {
  const ServerSetting({
    required this.key,
    required this.value,
    required this.min,
    required this.max,
    required this.description,
    this.hasTesterMode = false,
  });

  factory ServerSetting.fromMap(Map<String, dynamic> map) => ServerSetting(
    key: map['key'] as String,
    value: map['value'] as int,
    min: map['min'] as int,
    max: map['max'] as int,
    description: map['description'] as String,
    hasTesterMode: map['tester_mode'] == true,
  );

  final String key;
  final int value;
  final int min;
  final int max;

  /// In Hungarian, from the database, so that a new setting needs no new app.
  final String description;

  /// A switch with a third value, [testersOnly].
  final bool hasTesterMode;

  static const testersOnly = 2;

  bool get isSwitch => min == 0 && max == 1;
}

class SettingChange {
  const SettingChange({
    required this.key,
    required this.oldValue,
    required this.newValue,
    required this.changedAt,
    required this.changedBy,
  });

  factory SettingChange.fromMap(Map<String, dynamic> map) => SettingChange(
    key: map['key'] as String,
    oldValue: map['old_value'] as String,
    newValue: map['new_value'] as String? ?? '',
    changedAt: DateTime.parse(map['changed_at'] as String),
    changedBy: map['changed_by'] as String,
  );

  final String key;
  final String oldValue;
  final String newValue;
  final DateTime changedAt;

  /// A nickname, or the database user for a change made on the server.
  final String changedBy;
}
