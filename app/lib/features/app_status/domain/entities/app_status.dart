/// 관리자가 정한 앱의 최소 버전과 점검 상태.
class AppStatus {
  const AppStatus({
    required this.minVersion,
    required this.storeUrl,
    required this.updateMessage,
    required this.schoolAppUrl,
    required this.maintenance,
  });

  final String minVersion;

  /// 아직 스토어 주소를 등록하지 않았으면 null이다.
  final String? storeUrl;
  final String updateMessage;

  /// 아이폰에서 세종대 앱을 여는 주소. 모르거나 안드로이드면 null이다.
  final String? schoolAppUrl;

  /// 점검 중이 아니면 null이다.
  final Maintenance? maintenance;
}

class Maintenance {
  const Maintenance({required this.message, required this.endsAt});

  final String message;

  /// 끝나는 예정 시각. 정하지 않았으면 null이다.
  final DateTime? endsAt;
}

/// [version]이 [minimum]보다 낮은지. 1.10.0은 1.9.0보다 높다. 읽지 못하는 값이면 앱을 막지 않는다.
bool isOlderVersion(String version, String minimum) {
  final mine = _numbers(version), least = _numbers(minimum);
  if (mine == null || least == null) return false;
  for (var i = 0; i < 3; i++) {
    if (mine[i] != least[i]) return mine[i] < least[i];
  }
  return false;
}

List<int>? _numbers(String version) {
  final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)').firstMatch(version);
  return match == null ? null : [for (var i = 1; i <= 3; i++) int.parse(match.group(i)!)];
}
