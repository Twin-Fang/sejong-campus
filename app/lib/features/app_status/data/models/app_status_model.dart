import '../../domain/entities/app_status.dart';

/// 서버의 AppStatusResponse. [platform]은 ios나 android다.
AppStatus appStatusFromJson(Map<String, dynamic> json, String platform) {
  final app = json[platform] as Map<String, dynamic>;
  final maintenance = json['maintenance'] as Map<String, dynamic>;
  final endsAt = maintenance['endsAt'] as String?;
  return AppStatus(
    minVersion: app['minVersion'] as String,
    storeUrl: app['storeUrl'] as String?,
    updateMessage: app['updateMessage'] as String,
    schoolAppUrl: app['schoolAppUrl'] as String?,
    maintenance: maintenance['enabled'] as bool
        ? Maintenance(message: maintenance['message'] as String, endsAt: endsAt == null ? null : DateTime.parse(endsAt))
        : null,
  );
}
