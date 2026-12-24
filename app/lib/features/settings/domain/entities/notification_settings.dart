typedef NotificationToggle = ({String code, String label, bool enabled});

/// 서버가 정한 알림 종류와 켜짐. [groups]는 종류를 묶은 이름과 그 안의 것들이다.
class NotificationSettings {
  const NotificationSettings({required this.enabled, required this.groups, required this.interests});

  final bool enabled;
  final Map<String, List<NotificationToggle>> groups;
  final List<NotificationToggle> interests;

  NotificationSettings withEnabled(bool enabled) =>
      NotificationSettings(enabled: enabled, groups: groups, interests: interests);

  NotificationSettings withOption(String code, bool enabled) => NotificationSettings(
    enabled: this.enabled,
    groups: {for (final MapEntry(:key, :value) in groups.entries) key: _set(value, code, enabled)},
    interests: interests,
  );

  NotificationSettings withInterest(String code, bool enabled) =>
      NotificationSettings(enabled: this.enabled, groups: groups, interests: _set(interests, code, enabled));

  static List<NotificationToggle> _set(List<NotificationToggle> toggles, String code, bool enabled) => [
    for (final toggle in toggles) toggle.code == code ? (code: code, label: toggle.label, enabled: enabled) : toggle,
  ];
}
