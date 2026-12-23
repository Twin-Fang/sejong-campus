import '../entities/app_status.dart';

/// 실패하면 AppException을 던진다.
abstract interface class AppStatusRepository {
  Future<AppStatus> getStatus();

  /// 설치된 앱의 버전. 예: 1.2.0
  Future<String> getInstalledVersion();
}
