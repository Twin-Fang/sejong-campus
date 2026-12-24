import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'providers/notifications_provider.dart';

/// 누른 푸시가 가리키는 화면을 연다. [data]는 서버(NotificationSender)가 넣은 값이다.
/// 동아리 모집은 저장한 동아리로, 공지가 하나면 그 공지로, 묶음이면 알림 상세로, 둘 다 없으면(서비스 공지) 알림함으로 간다.
void openNotification(ProviderContainer container, GoRouter router, Map<String, dynamic> data) {
  final id = data['notificationId'] as String?;
  final noticeId = data['noticeId'] as String?;
  if (data['type'] == 'CLUB_RECRUIT') {
    router.push('/clubs/mine');
    if (id != null) markRead(container, id).ignore();
    return;
  }
  if (noticeId == null) {
    router.push(id == null ? '/notifications' : '/notifications/$id');
    return;
  }
  router.push('/notices/$noticeId');
  // 읽음으로 바꾸지 못해도 공지는 볼 수 있다
  if (id != null) markRead(container, id).ignore();
}
