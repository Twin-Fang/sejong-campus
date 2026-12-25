import '../../menu/domain/entities/app_feature.dart';

/// 전체 메뉴에 없거나 메뉴와 이름이 다른 화면의 이름.
const _others = {
  '/study': '수업',
  '/study/schedule': '시간표',
  '/study/grades': '성적과 졸업 요건',
  '/community': '커뮤니티',
  '/chat': '채팅',
  '/notices': '공지',
  '/credit': '크레딧',
  '/members': '프로필',
};

String? _lastScreen;

/// 오류 제보에 함께 보낼 "보던 화면". 앱을 켠 뒤로 남길 만한 화면을 보지 않았으면 null이다.
String? get lastScreen => _lastScreen;

/// 화면을 옮길 때마다 부른다. 문의하러 오려면 내 정보나 설정을 지나므로 이름이 없는 그 화면들은 남기지 않는다.
void rememberScreen(String path) => _lastScreen = _nameOf(path) ?? _lastScreen;

String? _nameOf(String path) {
  if (path == '/') return '홈';
  final names = {
    for (final feature in AppFeature.values)
      if (feature.kind != FeatureKind.tab && feature != AppFeature.settings) feature.path: feature.label,
    ..._others,
  };
  // 안의 화면은 가장 자세한 주소의 이름으로 본다
  final places = names.keys.where((place) => path == place || path.startsWith('$place/')).toList()
    ..sort((a, b) => b.length - a.length);
  return places.isEmpty ? null : names[places.first];
}
