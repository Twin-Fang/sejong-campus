/// 켜고 끄는 알림 하나. [code]는 서버의 이름이다.
class NotificationSwitch {
  const NotificationSwitch({required this.code, required this.label, required this.enabled, this.group = ''});

  final String code;
  final String label;
  final bool enabled;

  /// 화면에서 묶어 보이는 제목.
  final String group;

  NotificationSwitch withEnabled(bool enabled) =>
      NotificationSwitch(code: code, label: label, enabled: enabled, group: group);
}

class NotificationSettings {
  const NotificationSettings({
    required this.enabled,
    required this.options,
    required this.interests,
    required this.keywords,
  });

  static const maxKeywords = 10;
  static const minKeywordLength = 2;
  static const maxKeywordLength = 20;

  /// 꺼도 아래 종류별 설정은 남는다.
  final bool enabled;
  final List<NotificationSwitch> options;
  final List<NotificationSwitch> interests;
  final List<String> keywords;

  NotificationSettings apply(NotificationSettingsChange change) => NotificationSettings(
    enabled: change.enabled ?? enabled,
    options: _applied(options, change.options),
    interests: _applied(interests, change.interests),
    keywords: change.keywords ?? keywords,
  );

  static List<NotificationSwitch> _applied(List<NotificationSwitch> rows, Map<String, bool> changes) => [
    for (final row in rows) row.withEnabled(changes[row.code] ?? row.enabled),
  ];
}

/// 바꿀 것만 담는다. [keywords]는 전체 목록이다.
class NotificationSettingsChange {
  const NotificationSettingsChange({this.enabled, this.options = const {}, this.interests = const {}, this.keywords});

  final bool? enabled;
  final Map<String, bool> options;
  final Map<String, bool> interests;
  final List<String>? keywords;
}
