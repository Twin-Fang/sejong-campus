import '../../../notice/domain/entities/notice.dart';

/// 알림함의 알림 하나.
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
    required this.noticeCount,
    required this.path,
  });

  final String id;
  final String title;
  final String body;
  final bool read;
  final DateTime createdAt;

  /// 알림에 든 공지 수. 서비스 공지는 0이다.
  final int noticeCount;

  /// 눌렀을 때 열 화면. 없으면 알림 상세를 연다.
  final String? path;
}

class NotificationDetail {
  const NotificationDetail({required this.item, required this.notices});

  final NotificationItem item;
  final List<Notice> notices;
}
