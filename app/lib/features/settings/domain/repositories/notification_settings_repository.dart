import '../entities/notification_settings.dart';

abstract interface class NotificationSettingsRepository {
  Future<NotificationSettings> get();

  Future<void> setEnabled(bool enabled);

  Future<void> setDomain(String code, bool enabled);

  Future<void> setKind(String code, bool enabled);

  Future<void> setQuiet(QuietHours quiet);

  /// 목록 전체를 바꾼다.
  Future<void> setKeywords(List<String> keywords);
}
