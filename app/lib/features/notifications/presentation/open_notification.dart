import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/links/open_link.dart';
import '../../app_status/presentation/open_attendance.dart';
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
  openNotificationPath(container, router, path);
  // 읽음으로 바꾸지 못해도 화면은 볼 수 있다
  if (id != null) markRead(container, id).ignore();
}

/// 앱에 있는 화면이면 앱에서, 없으면 웹에서 연다. 새 기능의 알림이 와도 앱을 다시 배포하지 않고 열 수 있다.
/// 수업 알림이면 출석할 수 있는 동안 세종대 앱까지 연다. 열지 못하면 시간표에 출석 단추가 있다.
void openNotificationPath(ProviderContainer container, GoRouter router, String path) {
  final uri = Uri.parse(path);
  if (router.configuration.findMatch(uri).isError) {
    openWebPage(path).ignore();
  } else if (router.routerDelegate.currentConfiguration.lastOrNull?.matchedLocation != path) {
    // 이미 보고 있는 화면(채팅방)이면 또 쌓지 않는다
    router.push(path);
  }
  final attendUntil = int.tryParse(uri.queryParameters['attendUntil'] ?? '');
  if (attendUntil != null && DateTime.now().millisecondsSinceEpoch < attendUntil) openAttendance(container).ignore();
}
