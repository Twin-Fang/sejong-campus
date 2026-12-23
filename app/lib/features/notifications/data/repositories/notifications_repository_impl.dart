import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/notification_item.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_remote_data_source.dart';
import '../models/notification_models.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  const NotificationsRepositoryImpl(this._remote);

  final NotificationsRemoteDataSource _remote;

  @override
  Future<List<NotificationItem>> getNotifications() => guardRequest(
    () async => [
      for (final row in (await _remote.getNotifications())['content'] as List)
        notificationFromJson(row as Map<String, dynamic>),
    ],
  );

  @override
  Future<NotificationDetail> getNotification(String id) =>
      guardRequest(() async => notificationDetailFromJson(await _remote.getNotification(id)));

  @override
  Future<int> countUnread() => guardRequest(() async => (await _remote.getUnreadCount())['count'] as int);

  @override
  Future<void> read(String id) => guardRequest(() => _remote.putRead(id));

  @override
  Future<void> readAll() => guardRequest(_remote.putReadAll);

  @override
  Future<NotificationSettings> getSettings() =>
      guardRequest(() async => notificationSettingsFromJson(await _remote.getSettings()));

  @override
  Future<NotificationSettings> updateSettings(NotificationSettingsChange change) => guardRequest(
    () async => notificationSettingsFromJson(await _remote.patchSettings(notificationSettingsChangeToJson(change))),
  );
}
