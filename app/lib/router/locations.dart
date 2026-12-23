/// 로그인과 첫 설정의 주소. [from]은 마친 뒤 갈 화면이고, 없으면 보던 화면으로 돌아간다.
String loginLocation([String? from]) => _withFrom('/login', from);

String onboardingLocation([String? from]) => _withFrom('/onboarding', from);

String _withFrom(String path, String? from) =>
    Uri(path: path, queryParameters: from == null ? null : {'from': from}).toString();
