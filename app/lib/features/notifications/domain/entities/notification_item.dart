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
  });

  final String id;
  final String title;
  final String body;
  final bool read;
  final DateTime createdAt;

  /// 알림에 든 공지 수. 서비스 공지는 0이다.
  final int noticeCount;
}

class NotificationDetail {
  const NotificationDetail({required this.item, required this.notices});

  final NotificationItem item;
  final List<Notice> notices;
}
