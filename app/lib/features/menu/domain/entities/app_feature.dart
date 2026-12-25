/// 기능이 열리는 곳: 하단 탭, 앱 화면, 로그인해야 보이는 앱 화면.
enum FeatureKind { tab, screen, memberScreen }

/// 전체 메뉴와 홈의 바로가기가 함께 쓰는 기능 목록. 이름은 웹의 전체 메뉴와 같다.
enum AppFeature {
  map('지도', '/map', FeatureKind.screen),
  cafeteria('교내 식당', '/cafeteria', FeatureKind.memberScreen),
  classroom('공간 예약', '/classrooms', FeatureKind.screen),
  readingRoom('열람실', '/reading-rooms', FeatureKind.screen),
  community('게시판', '/community?tab=boards', FeatureKind.tab),
  clubs('동아리', '/clubs', FeatureKind.screen),
  market('장터', '/market', FeatureKind.memberScreen),
  services('세종 앱 모음', '/services', FeatureKind.screen),
  freshman('신입생 꿀팁', '/freshman', FeatureKind.screen),
  timetable('시간표 짜기', '/timetable', FeatureKind.memberScreen),
  registration('수강신청 연습', '/registration', FeatureKind.memberScreen),
  reviews('강의평', '/reviews', FeatureKind.memberScreen),
  evaluation('학교 강의평가', '/reviews/evaluation', FeatureKind.memberScreen, isNew: true),
  exams('족보', '/exams', FeatureKind.memberScreen),
  classics('고전독서 시험 예약', '/classics', FeatureKind.memberScreen, isNew: true),
  graduate('대학원 모집', '/graduate', FeatureKind.screen),
  labs('대학원 연구실', '/graduate/labs', FeatureKind.screen),
  recruits('연구실 모집', '/graduate/recruits', FeatureKind.memberScreen),
  search('질문', '/search', FeatureKind.screen),
  knowledge('내 브레인', '/knowledge', FeatureKind.screen),
  bookmark('저장한 공지', '/saved', FeatureKind.memberScreen),
  person('내 정보', '/me', FeatureKind.tab);

  const AppFeature(this.label, this.path, this.kind, {this.isNew = false});

  final String label;
  final String path;
  final FeatureKind kind;

  /// 새로 메뉴에 올린 기능. 메뉴를 한 번 보기 전까지 표시가 붙는다.
  final bool isNew;

  // 그림 파일의 이름은 값의 이름과 같다. 하단 탭에 있는 것은 그 그림을 함께 쓴다
  String get icon => 'assets/icons/$name.svg';
}

const menuGroups = {
  '수업': [
    AppFeature.timetable,
    AppFeature.registration,
    AppFeature.reviews,
    AppFeature.evaluation,
    AppFeature.exams,
    AppFeature.classroom,
    AppFeature.readingRoom,
    AppFeature.classics,
  ],
  '커뮤니티': [AppFeature.community, AppFeature.clubs, AppFeature.market],
  '캠퍼스': [AppFeature.map, AppFeature.cafeteria, AppFeature.services, AppFeature.freshman],
  '대학원': [AppFeature.graduate, AppFeature.labs, AppFeature.recruits],
  '마이': [AppFeature.search, AppFeature.knowledge, AppFeature.bookmark, AppFeature.person],
};

/// 홈에 한 줄로 놓는 기능. 대학원 연구실은 대학원 모집 화면에서 간다.
const homeShortcuts = [
  AppFeature.map,
  AppFeature.cafeteria,
  AppFeature.clubs,
  AppFeature.market,
  AppFeature.graduate,
  AppFeature.services,
];
