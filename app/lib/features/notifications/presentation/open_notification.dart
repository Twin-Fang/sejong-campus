import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/links/open_link.dart';
import 'providers/notifications_provider.dart';

/// 누른 푸시가 가리키는 화면을 연다. [data]는 서버(PushService)가 넣은 값이다.
/// 열 화면(path)이 없으면 알림 상세로 간다.
void openNotification(ProviderContainer container, GoRouter router, Map<String, dynamic> data) {
  final id = data['notificationId'] as String?;
  final path = data['path'] as String?;
  if (path == null) {
    router.push(id == null ? '/notifications' : '/notifications/$id');
    return;
  }
  openNotificationPath(router, path);
  // 읽음으로 바꾸지 못해도 화면은 볼 수 있다
  if (id != null) markRead(container, id).ignore();
}

/// 앱에 있는 화면이면 앱에서, 없으면 웹에서 연다. 새 기능의 알림이 와도 앱을 다시 배포하지 않고 열 수 있다.
void openNotificationPath(GoRouter router, String path) {
  if (router.configuration.findMatch(Uri.parse(path)).isError) {
    openWebPage(path).ignore();
  } else {
    router.push(path);
  }
}
