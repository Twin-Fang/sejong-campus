import '../../../notice/data/models/notice_model.dart';
import '../../domain/entities/notification_item.dart';
import '../../domain/entities/notification_settings.dart';

/// 서버의 NotificationResponse.
NotificationItem notificationFromJson(Map<String, dynamic> json) => NotificationItem(
  id: json['id'] as String,
  title: json['title'] as String,
  body: json['body'] as String,
  read: json['read'] as bool,
  createdAt: DateTime.parse(json['createdAt'] as String),
  noticeCount: json['noticeCount'] as int,
);

/// 서버의 NotificationDetailResponse.
NotificationDetail notificationDetailFromJson(Map<String, dynamic> json) => NotificationDetail(
  item: notificationFromJson(json['notification'] as Map<String, dynamic>),
  notices: [for (final notice in json['notices'] as List) noticeFromJson(notice as Map<String, dynamic>)],
);

/// 서버의 NotificationSettingResponse.
NotificationSettings notificationSettingsFromJson(Map<String, dynamic> json) => NotificationSettings(
  enabled: json['enabled'] as bool,
  options: _switches(json['options']),
  interests: _switches(json['interests']),
  keywords: (json['keywords'] as List).cast<String>(),
);

Map<String, dynamic> notificationSettingsChangeToJson(NotificationSettingsChange change) => {
  'enabled': ?change.enabled,
  if (change.options.isNotEmpty) 'options': change.options,
  if (change.interests.isNotEmpty) 'interests': change.interests,
  'keywords': ?change.keywords,
};

List<NotificationSwitch> _switches(Object? rows) => [
  for (final row in (rows as List).cast<Map<String, dynamic>>())
    NotificationSwitch(
      code: row['code'] as String,
      label: row['label'] as String,
      enabled: row['enabled'] as bool,
      group: row['group'] as String? ?? '',
    ),
];
