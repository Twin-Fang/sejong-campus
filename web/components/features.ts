import { isPlace } from "./Nav";

/** isNew는 새로 메뉴에 올린 기능이다. 메뉴를 한 번 보기 전까지 표시가 붙는다 */
export type Feature = {
  href: string; label: string; isNew?: boolean;
  /** public/icons/menu의 파일 이름. 앱의 AppFeature 이름과 같다 */
  icon: string;
  /** 전체 메뉴에서 이름 아래에 보이는 한 줄. 서버의 FeatureGuide, 앱의 app_feature.dart와 같다 */
  about: string;
  /** 이름과 설명에 없지만 이 기능을 찾을 때 칠 만한 말 */
  keywords: string;
};

/** 서비스의 모든 기능. 전체 메뉴와 홈 바로가기가 이 목록을 같이 쓴다 */
export const FEATURE_GROUPS: { title: string; items: Feature[] }[] = [
  { title: "수업", items: [
    { href: "/courses", label: "내 과목", icon: "courses", isNew: true, about: "과제와 영상 마감, 과목 공지를 모아 봐요", keywords: "집현캠퍼스 이러닝 숙제 수업 강의" },
    { href: "/timetable", label: "시간표 짜기", icon: "timetable", about: "강의를 골라 시간표를 만들어요", keywords: "마법사 만들기 수업 학점 공강" },
    { href: "/registration", label: "수강신청 연습", icon: "registration", about: "실제 화면처럼 미리 해 봐요", keywords: "수강 신청 티켓팅 매크로" },
    { href: "/reviews", label: "강의평", icon: "reviews", about: "먼저 들은 학생의 평가를 봐요", keywords: "강의 평가 교수 후기 꿀강 별점" },
    { href: "/reviews/evaluation", label: "학교 강의평가", icon: "evaluation", isNew: true, about: "학교 강의평가를 한 번에 끝내요", keywords: "강평 만족도 강의의견 교수" },
    { href: "/study-timer", label: "공부 타이머", icon: "studyTimer", isNew: true, about: "공부한 시간을 재고 순위를 봐요", keywords: "스톱워치 열공 집중 시간 재기 기록 랭킹 친구 학과 학년" },
    { href: "/exams", label: "족보", icon: "exams", about: "시험 자료를 보고 올려요", keywords: "기출 중간고사 기말고사 문제" },
    { href: "/quizzes", label: "퀴즈", icon: "quiz", isNew: true, about: "문제를 만들고 다 함께 풀어요", keywords: "카훗 문제 풀기 시험 공부 스터디 복습 쪽지 시험 OX 객관식 단답형 방 코드 AI 연결 Claude ChatGPT" },
    { href: "/classrooms", label: "공간 예약", icon: "classroom", about: "빈 강의실과 스터디룸을 찾아 예약해요", keywords: "자리 라운지 S-Lounge 회의실 팀플 도서관 학술정보원" },
    { href: "/classrooms/reading", label: "열람실", icon: "readingRoom", about: "도서관에 빈자리가 있는지 봐요", keywords: "자리 좌석 공부 학술정보원" },
    { href: "/classics", label: "고전독서 시험 예약", icon: "classics", isNew: true, about: "책과 시간을 골라 시험을 예약해요", keywords: "졸업 인증 고특 독서" },
  ] },
  { title: "커뮤니티", items: [
    { href: "/community/boards", label: "게시판", icon: "community", about: "세종대 학생끼리 묻고 이야기해요", keywords: "커뮤니티 글 익명 자유 새내기 댓글" },
    { href: "/community?tab=feed", label: "피드", icon: "feed", about: "사진과 스토리를 올리고 봐요", keywords: "인스타 커뮤니티 친구" },
    { href: "/community/gather", label: "같이 하기", icon: "gather", isNew: true, about: "밥, 택시, 팀플을 같이할 사람을 모아요", keywords: "같이 먹기 밥약 점심 저녁 택시 동승 합승 카풀 터미널 공항 프로젝트 공모전 스터디 조별 과제 팀원 모집 운동 취미" },
    { href: "/chat", label: "채팅", icon: "chat", isNew: true, about: "친구, 팀, 과목 채팅을 모아 봐요", keywords: "대화 메시지 톡 팀플 조별 과제 채팅방" },
    { href: "/emoticons", label: "이모티콘", icon: "emoticons", isNew: true, about: "채팅에서 쓸 이모티콘을 받아요", keywords: "스티커 이모지 캐릭터 그림 디자인 채팅 만들기" },
    { href: "/friends", label: "친구", icon: "friends", isNew: true, about: "QR이나 이름으로 친구를 추가해요", keywords: "친구 찾기 신청 큐알" },
    { href: "/meets", label: "약속", icon: "meets", isNew: true, about: "되는 시간을 모아 만날 때를 정해요", keywords: "일정 조율 모임 회의 팀플 조별 과제 시간 투표 스케줄" },
    { href: "/games", label: "미니게임", icon: "games", isNew: true, about: "점심 메뉴와 사다리, 룰렛을 혼자나 같이 해요", keywords: "게임 점메추 뭐 먹지 밥 추천 사다리 타기 돌림판 뽑기 내기 벌칙 당번 제비뽑기" },
    { href: "/events", label: "행사", icon: "events", isNew: true, about: "선착순과 추첨 행사를 신청하고 받아요", keywords: "간식 나눔 이벤트 티켓 학생회 당첨 야식 줄 응모 QR" },
    { href: "/promotions", label: "이벤트", icon: "promotions", isNew: true, about: "추첨과 선착순 경품, 크레딧을 받아요", keywords: "기프티콘 응모 당첨 커피 쿠폰 선물 경품 추첨 세종캠퍼스" },
    { href: "/clubs", label: "동아리", icon: "clubs", about: "모집 중인 동아리를 찾아봐요", keywords: "소모임 가입 부원 지원" },
    { href: "/market", label: "장터", icon: "market", about: "사고팔고, 같이 사고, 심부름을 부탁해요", keywords: "중고 거래 전공책 교재 판매 팔기 사기 공동구매 공구 심부름 나눔 알바" },
  ] },
  { title: "캠퍼스", items: [
    { href: "/map", label: "지도", icon: "map", about: "건물 위치와 오늘 행사를 봐요", keywords: "길 찾기 캠퍼스 관심 편의점 편의시설" },
    { href: "/nearby", label: "학교 주변", icon: "nearby", isNew: true, about: "학생이 추천한 맛집과 제휴 매장을 봐요", keywords: "제휴 할인 학생회 맛집 밥집 카페 술집 화양리 건대 군자 점심 저녁 회식 가게 식당 추천" },
    { href: "/cafeteria", label: "교내 식당", icon: "cafeteria", about: "식당 메뉴와 가격, 영업시간을 봐요", keywords: "밥 학식 점심 저녁 아침 학생회관 학관 기숙사 식단" },
    { href: "/notices?tab=student", label: "학생 소식", icon: "studentNews", isNew: true, about: "학생과 동아리, 학생회가 여는 공연, 전시, 대회를 봐요", keywords: "포스터 홍보 공연 전시회 대회 모집 교내 행사 에브리타임" },
    { href: "/services", label: "세종 앱 모음", icon: "services", about: "학교생활에 쓸 만한 앱을 모았어요", keywords: "사이트 서비스 홍보 개발" },
    { href: "/freshman", label: "신입생 꿀팁", icon: "freshman", about: "입학하고 챙길 일을 알려 줘요", keywords: "새내기 1학년 오티 입학" },
  ] },
  { title: "대학원", items: [
    { href: "/graduate", label: "대학원 모집", icon: "graduate", about: "대학원 모집 일정을 봐요", keywords: "석사 박사 원서 접수 진학" },
    { href: "/graduate/labs", label: "대학원 연구실", icon: "labs", about: "연구분야로 교수와 연구실을 찾아요", keywords: "랩 랩실 전공" },
    { href: "/graduate/recruits", label: "연구실 모집", icon: "recruits", about: "연구생을 찾는 글을 모아 봐요", keywords: "학부연구생 랩 석사 박사 인턴" },
  ] },
  { title: "마이", items: [
    { href: "/search", label: "질문", icon: "search", about: "공지와 기능을 물어보면 찾아 드려요", keywords: "AI 챗봇 검색 도움말" },
    { href: "/knowledge", label: "내 브레인", icon: "knowledge", about: "저장한 공지를 이어서 봐요", keywords: "지식 그래프 서류 마감" },
    { href: "/todos", label: "할 일", icon: "todos", isNew: true, about: "날짜마다 할 일을 적고 체크해요", keywords: "투두 체크리스트 계획 플래너 습관 과제 마감 약속 응원" },
    { href: "/saved", label: "저장한 공지", icon: "bookmark", about: "저장한 공지를 마감 순서로 봐요", keywords: "북마크 책갈피 스크랩 장학금" },
    { href: "/me", label: "내 정보", icon: "person", about: "지원할 수 있는 공지와 성적을 봐요", keywords: "마이페이지 학점 졸업 요건 장학금 등록금 역량 크레딧 미션 프로필 관심 분야 알림 설정 문의 비밀번호 로그아웃 탈퇴" },
  ] },
];

const FEATURES = FEATURE_GROUPS.flatMap((g) => g.items);

const pick = (hrefs: string[]) => hrefs.map((href) => FEATURES.find((f) => f.href === href)!);

/** 휴대폰의 홈 바로가기: 아래 메뉴 안에 없는 기능. 앱과 같다 */
export const SHORTCUTS = pick(["/map", "/promotions", "/games", "/clubs", "/market", "/cafeteria", "/graduate", "/graduate/labs", "/services"]);
/** 넓은 화면에는 아래 메뉴가 없어 더 보인다. 지도는 머리줄에 있다 */
export const WIDE_SHORTCUTS = pick(["/promotions", "/games", "/cafeteria", "/classrooms", "/timetable", "/registration", "/reviews", "/exams", "/clubs", "/market", "/graduate", "/graduate/labs", "/services"]);

/** 지금 화면의 기능. 연구실 화면에서 대학원 모집까지 고른 것으로 보이지 않게 가장 자세한 주소 하나만 고른다 */
export const currentFeature = (path: string) =>
  FEATURES.filter((f) => isPlace(path, f.href)).sort((a, b) => b.href.length - a.href.length)[0]?.href;
