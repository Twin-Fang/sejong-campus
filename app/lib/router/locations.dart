/// 로그인과 첫 설정의 주소. [from]은 마친 뒤 갈 화면이고, 없으면 보던 화면으로 돌아간다.
String loginLocation([String? from]) => _withFrom('/login', from);

String onboardingLocation([String? from]) => _withFrom('/onboarding', from);

String _withFrom(String path, String? from) =>
    Uri(path: path, queryParameters: from == null ? null : {'from': from}).toString();

/// 로그인해야 열 수 있는 화면. 홈, 관심 지도, 공지 상세는 누구나 본다.
bool requiresLogin(String path) =>
    const {'/search', '/community', '/knowledge', '/saved', '/me'}.contains(path) || path.startsWith('/community/');
