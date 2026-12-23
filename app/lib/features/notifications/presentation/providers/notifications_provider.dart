import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/notification_item.dart';
import '../../notifications_providers.dart';

/// 받은 알림. 새것이 앞이다.
final notificationsProvider = FutureProvider.autoDispose<List<NotificationItem>>((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return const [];
  return ref.watch(notificationsRepositoryProvider).getNotifications();
});

/// 읽지 않은 알림 수. 로그인하지 않았으면 0이다.
final unreadCountProvider = FutureProvider.autoDispose<int>((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return 0;
  return ref.watch(notificationsRepositoryProvider).countUnread();
});

final notificationDetailProvider = FutureProvider.autoDispose.family<NotificationDetail, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(notificationsRepositoryProvider).getNotification(id);
});

/// 읽음으로 바꾸고 목록과 안 읽은 수를 다시 받는다. [id]가 null이면 모두 읽는다.
Future<void> markRead(ProviderContainer container, String? id) async {
  final repository = container.read(notificationsRepositoryProvider);
  await (id == null ? repository.readAll() : repository.read(id));
  container
    ..invalidate(notificationsProvider)
    ..invalidate(unreadCountProvider);
}
