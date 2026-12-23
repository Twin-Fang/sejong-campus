import '../entities/notification_item.dart';
import '../entities/notification_settings.dart';

/// 받은 알림과 알림 설정. 실패하면 AppException을 던진다.
abstract interface class NotificationsRepository {
  /// 최근 30일 동안 받은 알림. 새것이 앞이다.
  Future<List<NotificationItem>> getNotifications();

  Future<NotificationDetail> getNotification(String id);

  Future<int> countUnread();

  Future<void> read(String id);

  Future<void> readAll();

  Future<NotificationSettings> getSettings();

  /// 바뀐 뒤의 설정을 돌려준다.
  Future<NotificationSettings> updateSettings(NotificationSettingsChange change);
}
