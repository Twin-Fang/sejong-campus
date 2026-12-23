import '../entities/notification_settings.dart';

abstract interface class NotificationSettingsRepository {
  Future<NotificationSettings> get();

  Future<void> setEnabled(bool enabled);

  Future<void> setOption(String code, bool enabled);

  Future<void> setInterest(String code, bool enabled);
}
