import '../entities/notification_settings.dart';

abstract interface class NotificationSettingsRepository {
  Future<NotificationSettings> get();

  Future<void> setEnabled(bool enabled);

  Future<void> setOption(String code, bool enabled);

  Future<void> setInterest(String code, bool enabled);

  /// 목록 전체를 바꾼다.
  Future<void> setKeywords(List<String> keywords);
}
