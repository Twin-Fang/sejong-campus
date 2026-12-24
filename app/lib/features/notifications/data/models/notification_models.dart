import '../../../notice/data/models/notice_model.dart';
import '../../domain/entities/notification_item.dart';

/// 서버의 NotificationResponse.
NotificationItem notificationFromJson(Map<String, dynamic> json) => NotificationItem(
  id: json['id'] as String,
  title: json['title'] as String,
  body: json['body'] as String,
  read: json['read'] as bool,
  createdAt: DateTime.parse(json['createdAt'] as String),
  noticeCount: json['noticeCount'] as int,
  path: json['path'] as String?,
);

/// 서버의 NotificationDetailResponse.
NotificationDetail notificationDetailFromJson(Map<String, dynamic> json) => NotificationDetail(
  item: notificationFromJson(json['notification'] as Map<String, dynamic>),
  notices: [for (final notice in json['notices'] as List) noticeFromJson(notice as Map<String, dynamic>)],
);
