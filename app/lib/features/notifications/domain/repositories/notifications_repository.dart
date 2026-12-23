import '../entities/notification_item.dart';

/// 받은 알림. 실패하면 AppException을 던진다.
abstract interface class NotificationsRepository {
  /// 최근 30일 동안 받은 알림. 새것이 앞이다.
  Future<List<NotificationItem>> getNotifications();

  Future<NotificationDetail> getNotification(String id);

  Future<int> countUnread();

  Future<void> read(String id);

  Future<void> readAll();
}
