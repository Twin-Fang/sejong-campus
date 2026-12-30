/// 기능이 열리는 곳: 하단 탭, 앱 화면, 로그인해야 보이는 앱 화면.
enum FeatureKind { tab, screen, memberScreen }

/// 전체 메뉴와 홈의 바로가기가 함께 쓰는 기능 목록. 이름은 웹의 전체 메뉴와 같다.
enum AppFeature {
  courses('내 과목', '/courses', FeatureKind.memberScreen, '과제와 영상 마감, 과목 공지를 모아 봐요', '집현캠퍼스 이러닝 숙제 수업 강의', isNew: true),
  map('지도', '/map', FeatureKind.screen, '건물 위치와 오늘 행사를 봐요', '길 찾기 캠퍼스 관심 편의점 편의시설'),
  cafeteria('교내 식당', '/cafeteria', FeatureKind.memberScreen, '식당 메뉴와 가격, 영업시간을 봐요', '밥 학식 점심 저녁 아침 학생회관 학관 기숙사 식단'),
  classroom('공간 예약', '/classrooms', FeatureKind.screen, '빈 강의실과 스터디룸을 찾아 예약해요', '자리 라운지 S-Lounge 회의실 팀플 도서관 학술정보원'),
  readingRoom('열람실', '/reading-rooms', FeatureKind.screen, '도서관에 빈자리가 있는지 봐요', '자리 좌석 공부 학술정보원'),
  community('게시판', '/community?tab=boards', FeatureKind.tab, '세종대 학생끼리 묻고 이야기해요', '커뮤니티 글 익명 자유 새내기 댓글'),
  feed('피드', '/community?tab=feed', FeatureKind.tab, '사진과 스토리를 올리고 봐요', '인스타 커뮤니티 친구'),
  gather(
    '같이 하기',
    '/community/gather',
    FeatureKind.memberScreen,
    '밥, 택시, 팀플을 같이할 사람을 모아요',
    '같이 먹기 밥약 점심 저녁 택시 동승 합승 카풀 터미널 공항 프로젝트 공모전 스터디 조별 과제 팀원 모집 운동 취미',
    isNew: true,
  ),
  chat('채팅', '/chat', FeatureKind.memberScreen, '친구, 팀, 과목 채팅을 모아 봐요', '대화 메시지 톡 팀플 조별 과제 채팅방', isNew: true),
  emoticons(
    '이모티콘',
    '/emoticons',
    FeatureKind.memberScreen,
    '채팅에서 쓸 이모티콘을 받아요',
    '스티커 이모지 캐릭터 그림 디자인 채팅 만들기',
    isNew: true,
  ),
  friends('친구', '/friends', FeatureKind.memberScreen, 'QR이나 이름으로 친구를 추가해요', '친구 찾기 신청 큐알', isNew: true),
  meets('약속', '/meets', FeatureKind.memberScreen, '되는 시간을 모아 만날 때를 정해요', '일정 조율 모임 회의 팀플 조별 과제 시간 투표 스케줄', isNew: true),
  games(
    '미니게임',
    '/games',
    FeatureKind.screen,
    '점심 메뉴와 사다리, 룰렛을 혼자나 같이 해요',
    '게임 점메추 뭐 먹지 밥 추천 사다리 타기 돌림판 뽑기 내기 벌칙 당번 제비뽑기',
    isNew: true,
  ),
  events(
    '행사',
    '/events',
    FeatureKind.memberScreen,
    '선착순과 추첨 행사를 신청하고 받아요',
    '간식 나눔 이벤트 티켓 학생회 당첨 야식 줄 응모 QR',
    isNew: true,
  ),
  promotions(
    '이벤트',
    '/promotions',
    FeatureKind.memberScreen,
    '추첨과 선착순 경품, 크레딧을 받아요',
    '기프티콘 응모 당첨 커피 쿠폰 선물 경품 추첨 세종캠퍼스',
    isNew: true,
  ),
  nearby(
    '학교 주변',
    '/nearby',
    FeatureKind.memberScreen,
    '학생이 추천한 맛집과 제휴 매장을 봐요',
    '제휴 할인 학생회 맛집 밥집 카페 술집 화양리 건대 군자 점심 저녁 회식 가게 식당 추천',
    isNew: true,
  ),
  clubs('동아리', '/clubs', FeatureKind.screen, '모집 중인 동아리를 찾아봐요', '소모임 가입 부원 지원'),
  market(
    '장터',
    '/market',
    FeatureKind.memberScreen,
    '사고팔고, 같이 사고, 심부름을 부탁해요',
    '중고 거래 전공책 교재 판매 팔기 사기 공동구매 공구 심부름 나눔 알바',
  ),
  studentNews(
    '학생 소식',
    '/notices?tab=student',
    FeatureKind.memberScreen,
    '학생과 동아리, 학생회가 여는 공연, 전시, 대회를 봐요',
    '포스터 홍보 공연 전시회 대회 모집 교내 행사 에브리타임',
    isNew: true,
  ),
  services('세종 앱 모음', '/services', FeatureKind.screen, '학교생활에 쓸 만한 앱을 모았어요', '사이트 서비스 홍보 개발'),
  freshman('신입생 꿀팁', '/freshman', FeatureKind.screen, '입학하고 챙길 일을 알려 줘요', '새내기 1학년 오티 입학'),
  timetable('시간표 짜기', '/timetable', FeatureKind.memberScreen, '강의를 골라 시간표를 만들어요', '마법사 만들기 수업 학점 공강'),
  registration('수강신청 연습', '/registration', FeatureKind.memberScreen, '실제 화면처럼 미리 해 봐요', '수강 신청 티켓팅 매크로'),
  reviews('강의평', '/reviews', FeatureKind.memberScreen, '먼저 들은 학생의 평가를 봐요', '강의 평가 교수 후기 꿀강 별점'),
  evaluation(
    '학교 강의평가',
    '/reviews/evaluation',
    FeatureKind.memberScreen,
    '학교 강의평가를 한 번에 끝내요',
    '강평 만족도 강의의견 교수',
    isNew: true,
  ),
  exams('족보', '/exams', FeatureKind.memberScreen, '시험 자료를 보고 올려요', '기출 중간고사 기말고사 문제'),
  quiz(
    '퀴즈',
    '/quizzes',
    FeatureKind.memberScreen,
    '문제를 만들고 다 함께 풀어요',
    '카훗 문제 풀기 시험 공부 스터디 복습 쪽지 시험 OX 객관식 단답형 방 코드 AI 연결 Claude ChatGPT',
    isNew: true,
  ),
  studyTimer(
    '공부 타이머',
    '/study-timer',
    FeatureKind.memberScreen,
    '공부한 시간을 재고 순위를 봐요',
    '스톱워치 열공 집중 시간 재기 기록 랭킹 친구 학과 학년',
    isNew: true,
  ),
  classics('고전독서 시험 예약', '/classics', FeatureKind.memberScreen, '책과 시간을 골라 시험을 예약해요', '졸업 인증 고특 독서', isNew: true),
  graduate('대학원 모집', '/graduate', FeatureKind.screen, '대학원 모집 일정을 봐요', '석사 박사 원서 접수 진학'),
  labs('대학원 연구실', '/graduate/labs', FeatureKind.screen, '연구분야로 교수와 연구실을 찾아요', '랩 랩실 전공'),
  recruits('연구실 모집', '/graduate/recruits', FeatureKind.memberScreen, '연구생을 찾는 글을 모아 봐요', '학부연구생 랩 석사 박사 인턴'),
  search('질문', '/search', FeatureKind.screen, '공지와 기능을 물어보면 찾아 드려요', 'AI 챗봇 검색 도움말'),
  knowledge('내 브레인', '/knowledge', FeatureKind.screen, '저장한 공지를 이어서 봐요', '지식 그래프 서류 마감'),
  todos('할 일', '/todos', FeatureKind.memberScreen, '날짜마다 할 일을 적고 체크해요', '투두 체크리스트 계획 플래너 습관 과제 마감 약속 응원', isNew: true),
  bookmark('저장한 공지', '/saved', FeatureKind.memberScreen, '저장한 공지를 마감 순서로 봐요', '북마크 책갈피 스크랩 장학금'),
  person('내 정보', '/me', FeatureKind.tab, '지원할 수 있는 공지와 성적을 봐요', '마이페이지 학점 졸업 요건 장학금 등록금 역량 크레딧 미션 프로필 관심 분야'),

  /// 홈을 꾸미는 화면은 앱에만 있어 웹의 전체 메뉴에는 없다.
  homeEdit('홈 꾸미기', '/home/edit', FeatureKind.memberScreen, '볼 소식과 바로가기, 순서를 골라요', '개인화 편집 위젯 숨기기 첫 화면 구성 바꾸기'),
  settings('설정', '/settings', FeatureKind.screen, '알림, 계정, 문의를 한곳에서 봐요', '알림 설정 진동 문의 비밀번호 로그아웃 탈퇴 약관 버전 집현캠퍼스 연결');

  const AppFeature(this.label, this.path, this.kind, this.about, this.keywords, {this.isNew = false});

  final String label;
  final String path;
  final FeatureKind kind;

  /// 전체 메뉴에서 이름 아래에 보이는 한 줄. 서버의 FeatureGuide, 웹의 features.ts와 같다.
  final String about;

  /// 이름과 설명에 없지만 이 기능을 찾을 때 칠 만한 말.
  final String keywords;

  /// 새로 메뉴에 올린 기능. 메뉴를 한 번 보기 전까지 표시가 붙는다.
  final bool isNew;

  // 그림 파일의 이름은 값의 이름과 같다. 웹의 public/icons/menu와 같은 그림이다
  String get icon => 'assets/icons/menu/$name.svg';
}

const menuGroups = {
  '수업': [
    AppFeature.courses,
    AppFeature.timetable,
    AppFeature.registration,
    AppFeature.reviews,
    AppFeature.evaluation,
    AppFeature.studyTimer,
    AppFeature.exams,
    AppFeature.quiz,
    AppFeature.classroom,
    AppFeature.readingRoom,
    AppFeature.classics,
  ],
  '커뮤니티': [
    AppFeature.community,
    AppFeature.feed,
    AppFeature.gather,
    AppFeature.chat,
    AppFeature.emoticons,
    AppFeature.friends,
    AppFeature.meets,
    AppFeature.games,
    AppFeature.events,
    AppFeature.promotions,
    AppFeature.clubs,
    AppFeature.market,
  ],
  '캠퍼스': [
    AppFeature.map,
    AppFeature.nearby,
    AppFeature.cafeteria,
    AppFeature.studentNews,
    AppFeature.services,
    AppFeature.freshman,
  ],
  '대학원': [AppFeature.graduate, AppFeature.labs, AppFeature.recruits],
  '마이': [
    AppFeature.search,
    AppFeature.knowledge,
    AppFeature.todos,
    AppFeature.bookmark,
    AppFeature.person,
    AppFeature.homeEdit,
    AppFeature.settings,
  ],
};

/// 홈에 한 줄로 놓는 기능. 대학원 연구실은 대학원 모집 화면에서 간다.
const homeShortcuts = [
  AppFeature.map,
  AppFeature.promotions,
  AppFeature.cafeteria,
  AppFeature.clubs,
  AppFeature.graduate,
  AppFeature.services,
];
