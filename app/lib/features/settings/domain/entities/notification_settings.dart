/// 켜고 끄는 알림 하나. 이름과 순서는 서버가 정해, 새 종류가 생겨도 앱을 고치지 않는다.
typedef NotificationToggle = ({String code, String label, bool enabled});

/// 알림을 묶은 도메인. 꺼도 안의 [kinds]는 고른 값을 그대로 기억한다.
class NotificationDomain {
  const NotificationDomain({required this.code, required this.label, required this.enabled, required this.kinds});

  final String code;
  final String label;
  final bool enabled;
  final List<NotificationToggle> kinds;

  NotificationDomain withEnabled(bool enabled) =>
      NotificationDomain(code: code, label: label, enabled: enabled, kinds: kinds);

  NotificationDomain withKind(String kindCode, bool enabled) => NotificationDomain(
    code: code,
    label: label,
    enabled: this.enabled,
    kinds: [
      for (final kind in kinds) kind.code == kindCode ? (code: kind.code, label: kind.label, enabled: enabled) : kind,
    ],
  );
}

/// 하루 안의 시각.
typedef ClockTime = ({int hour, int minute});

/// 소리 없이 받는 시간. [end]가 [start]보다 이르면 다음 날이다.
typedef QuietHours = ({bool enabled, ClockTime start, ClockTime end});

class NotificationSettings {
  const NotificationSettings({
    required this.enabled,
    required this.domains,
    required this.quiet,
    required this.keywords,
  });

  /// 등록한 키워드를 켜고 끄는 알림.
  static const keywordCode = 'KEYWORD';
  static const maxKeywords = 10;
  static const minKeywordLength = 2;
  static const maxKeywordLength = 20;

  final bool enabled;
  final List<NotificationDomain> domains;
  final QuietHours quiet;
  final List<String> keywords;

  NotificationSettings copyWith({
    bool? enabled,
    List<NotificationDomain>? domains,
    QuietHours? quiet,
    List<String>? keywords,
  }) => NotificationSettings(
    enabled: enabled ?? this.enabled,
    domains: domains ?? this.domains,
    quiet: quiet ?? this.quiet,
    keywords: keywords ?? this.keywords,
  );

  NotificationSettings withDomain(String code, NotificationDomain Function(NotificationDomain domain) change) =>
      copyWith(domains: [for (final domain in domains) domain.code == code ? change(domain) : domain]);
}
