import '../entities/notification_settings.dart';

abstract interface class NotificationSettingsRepository {
  Future<NotificationSettings> get();

  Future<void> setEnabled(bool enabled);

  Future<void> setDomain(String code, bool enabled);

  /// 종류를 켜고 끈다. [enabledDomain]을 주면 그 묶음도 함께 켠다.
  Future<void> setKinds(Map<String, bool> kinds, {String? enabledDomain});

  Future<void> setQuiet(QuietHours quiet);

  /// 목록 전체를 바꾼다.
  Future<void> setKeywords(List<String> keywords);
}
