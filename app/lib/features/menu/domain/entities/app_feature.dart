/// 기능이 열리는 곳: 하단 탭, 앱 화면, 로그인해야 보이는 앱 화면, 웹(아직 앱 화면이 없다).
enum FeatureKind { tab, screen, memberScreen, web }

/// 전체 메뉴와 홈의 바로가기가 함께 쓰는 기능 목록. 이름은 웹의 전체 메뉴와 같다.
enum AppFeature {
  map('지도', '/map', FeatureKind.tab),
  cafeteria('교내 식당', '/cafeteria', FeatureKind.memberScreen),
  classroom('빈 강의실 예약', '/classrooms', FeatureKind.memberScreen),
  community('커뮤니티', '/community', FeatureKind.web),
  clubs('동아리', '/clubs', FeatureKind.screen),
  market('책 장터', '/market', FeatureKind.memberScreen),
  services('학생 서비스', '/services', FeatureKind.screen),
  timetable('시간표 짜기', '/timetable', FeatureKind.memberScreen),
  registration('수강신청 연습', '/registration', FeatureKind.memberScreen),
  reviews('강의평', '/reviews', FeatureKind.memberScreen),
  exams('족보', '/exams', FeatureKind.memberScreen),
  graduate('대학원 모집', '/graduate', FeatureKind.screen),
  labs('대학원 연구실', '/graduate/labs', FeatureKind.screen),
  search('질문', '/search', FeatureKind.screen),
  knowledge('내 브레인', '/knowledge', FeatureKind.tab),
  bookmark('저장한 공지', '/saved', FeatureKind.memberScreen),
  person('내 정보', '/me', FeatureKind.tab);

  const AppFeature(this.label, this.path, this.kind);

  final String label;
  final String path;
  final FeatureKind kind;

  // 그림 파일의 이름은 값의 이름과 같다. 하단 탭에 있는 것은 그 그림을 함께 쓴다
  String get icon => 'assets/icons/$name.svg';
}

const menuGroups = {
  '캠퍼스': [
    AppFeature.map,
    AppFeature.cafeteria,
    AppFeature.classroom,
    AppFeature.community,
    AppFeature.clubs,
    AppFeature.market,
    AppFeature.services,
  ],
  '수업': [AppFeature.timetable, AppFeature.registration, AppFeature.reviews, AppFeature.exams],
  '대학원': [AppFeature.graduate, AppFeature.labs],
  '마이': [AppFeature.search, AppFeature.knowledge, AppFeature.bookmark, AppFeature.person],
};

const homeShortcuts = [
  AppFeature.cafeteria,
  AppFeature.classroom,
  AppFeature.timetable,
  AppFeature.registration,
  AppFeature.reviews,
  AppFeature.exams,
  AppFeature.clubs,
  AppFeature.market,
  AppFeature.graduate,
  AppFeature.labs,
  AppFeature.services,
];
