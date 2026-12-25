import '../../../notice/domain/entities/notice_category.dart';

/// 앱 화면으로 가는 링크. [category]는 공지 목록에서 먼저 골라 둘 분야다.
class TipLink {
  const TipLink(this.path, this.label, {this.category});

  final String path;
  final String label;
  final NoticeCategory? category;
}

class FreshmanTip {
  const FreshmanTip({required this.title, required this.text, required this.source, this.to, this.onHome = false});

  final String title;
  final String text;

  /// 학교 원문의 주소.
  final String source;
  final TipLink? to;

  /// 홈의 "챙길 일"에도 보인다. 해마다 바뀌지 않는 것만 고른다.
  final bool onHome;
}

class TipGroup {
  const TipGroup(this.name, this.tips);

  final String name;
  final List<FreshmanTip> tips;
}

// 글과 순서는 웹의 신입생 꿀팁(web/lib/freshman.ts)과 같다. 고칠 때는 두 곳과 확인한 날짜를 함께 고친다.
// 링크만 앱의 주소로 바꿔 적었다.
final freshmanCheckedOn = DateTime(2026, 12, 24);

const _kor = 'https://www.sejong.ac.kr/kor';
const _handbook = '$_kor/intro/notice3.do?mode=view&articleNo=891086'; // 2026-2학기 수강편람(첨부 PDF)
const _enroll = '$_kor/academics/register-for-class.do';
const _calendar = TipLink('/calendar', '학사일정 보기');
const _timetable = TipLink('/timetable', '시간표 짜기');

/// 시기별 할 일.
const freshmanStages = [
  TipGroup('입학 전', [
    FreshmanTip(
      title: '국가장학금 신청하기',
      text: '신입생도 한국장학재단에서 신청해요. 2027학년도 1학기 1차 신청은 2027년 1월 7일 오후 6시에 끝나요. 서류와 가구원 동의는 1월 14일 오후 6시까지예요.',
      source: '$_kor/intro/notice7.do?mode=view&articleNo=897688',
    ),
    FreshmanTip(
      title: '대학영어 레벨테스트 보기',
      text: '2026학년도 신입생은 2월에 온라인으로 봤고, 그 점수로 분반을 정했어요. 2027학년도 일정과 대상은 학사공지에서 확인해 주세요.',
      source: '$_kor/intro/notice3.do?mode=view&articleNo=863033',
    ),
    FreshmanTip(
      title: '학번 찾기',
      text: '2026학년도에는 2월 말부터 학사정보시스템의 ‘아이디찾기’에서 학번을 확인했어요. 로그인한 뒤에는 비밀번호부터 바꿔 주세요.',
      source: '$_kor/intro/notice3.do?mode=view&articleNo=863805',
    ),
    FreshmanTip(
      title: '수강신청하기',
      text: '2026학년도 1학기에는 신입생과 편입생이 2월 27일 하루 동안 신청했어요. 2027학년도 날짜는 학사공지에서 확인해 주세요.',
      source: '$_kor/intro/notice3.do?mode=view&articleNo=863806',
      to: _timetable,
    ),
    FreshmanTip(
      title: '등록 마치기',
      text: '등록금을 내고 수강신청까지 해야 등록이 끝나요. 수업료 전액을 장학금으로 받아도 0원 등록을 해야 해요.',
      source: '$_kor/academics/registration.do',
    ),
    FreshmanTip(
      title: '입학식 날짜 적어 두기',
      text: '2027학년도 입학식은 2027년 2월 22일이에요.',
      source: '$_kor/academics/academic-calendar.do',
      to: _calendar,
    ),
  ]),
  TipGroup('첫 주', [
    FreshmanTip(
      title: '내 분반과 강의실 확인하기',
      text: '학교가 미리 넣어 준 과목도 분반, 시간, 강의실을 꼭 확인해 주세요. 다른 반에서 들으면 F를 받을 수 있어요.',
      source: '$_kor/intro/notice3.do?mode=view&articleNo=863806',
      to: TipLink('/map', '지도에서 건물 찾기'),
    ),
    FreshmanTip(
      title: '수강신청한 과목 바꾸기',
      text: '개강 1주차에 신청한 과목을 빼거나 새로 넣을 수 있어요. 정확한 날짜는 학기마다 달라요.',
      source: _enroll,
      to: _calendar,
    ),
    FreshmanTip(
      title: '학생증 만들기',
      text: '내국인은 ‘KB스타뱅킹’ 앱에서 신청해요. 먼저 학사정보시스템에 사진이 등록되어 있어야 해요. 도서관에 들어가고 책을 빌릴 때 써요. 외국인은 은행 지점에서 신청해요.',
      source: '$_kor/academics/student-id-issuance.do',
      onHome: true,
    ),
    FreshmanTip(
      title: '와이파이 연결하기',
      text: '학번과 학사정보시스템 비밀번호로 연결해요.',
      source: '$_kor/unilife/wifi-guide.do',
      onHome: true,
    ),
  ]),
  TipGroup('첫 학기', [
    FreshmanTip(
      title: '결석 횟수 챙기기',
      text: '한 과목 수업의 4분의 1 이상을 결석하면 FA를 받아요. 수업이 16번이면 4번부터예요.',
      source: _handbook,
      onHome: true,
    ),
    FreshmanTip(
      title: '듣기 어려운 과목 철회하기',
      text: '정해진 기간에 철회할 수 있어요. 철회한 뒤에도 6학점 이상 남아야 하고, 다른 과목을 대신 넣을 수는 없어요. 학교가 한꺼번에 신청한 과목은 철회할 수 없어요.',
      source: _enroll,
      to: _calendar,
    ),
    FreshmanTip(
      title: '휴학 조건 알아 두기',
      text: '신입생은 입학하고 1년 동안 휴학할 수 없어요. 군입대나 4주 이상 입원하는 중병이면 할 수 있어요.',
      source: '$_kor/academics/leave-return.do',
    ),
  ]),
];

/// 주제별 팁.
const freshmanTopics = [
  TipGroup('수강신청', [
    FreshmanTip(
      title: '한 학기에 듣는 학점',
      text: '6학점부터 18학점까지 신청해요. 직전 학기에 16학점 이상 듣고 성적이 3.5 이상이면 21학점까지 늘어나요. (2026학년도 2학기 수강편람)',
      source: _handbook,
      to: _timetable,
    ),
    FreshmanTip(
      title: '학교가 넣어 주는 과목',
      text: '대학영어 같은 공통교양필수는 학교가 한꺼번에 신청해요. 내가 빼거나 반을 바꿀 수 없으니 그 시간을 비워 두세요.',
      source: _enroll,
    ),
    FreshmanTip(
      title: '관심과목 담기',
      text: '듣고 싶은 과목을 24학점까지 미리 담을 수 있어요. 담기만 하면 신청되지 않으니 수강신청 기간에 꼭 신청해 주세요.',
      source: _handbook,
    ),
  ]),
  TipGroup('졸업요건', [
    FreshmanTip(
      title: '졸업에 필요한 학점',
      text: '2026학년도 입학자는 130학점이에요. 건축학과(5년제)는 163학점, 사이버국방학과는 140학점이에요. 2027학년도 기준은 새 수강편람에서 확인해 주세요.',
      source: _handbook,
      to: TipLink('/study/grades', '내 졸업 요건 보기'),
    ),
    FreshmanTip(
      title: '졸업인증',
      text: '2023학년도 이후 입학자는 영어, 고전독서, 소프트웨어코딩 가운데 2개 이상을 통과해야 해요. 예체능대학은 기준이 다르고 면제되는 학과도 있어요.',
      source: '$_kor/academics/graduation.do',
      onHome: true,
    ),
    FreshmanTip(
      title: '균형교양',
      text: '2026학년도 입학자는 내 계열과 다른 4개 영역 중 3개에서 9학점을 들어요. 입학 연도마다 기준이 달라요.',
      source: _handbook,
    ),
  ]),
  TipGroup('장학금', [
    FreshmanTip(
      title: '신청해야 받는 장학금',
      text: '국가장학금, 국가근로, 어학우수장학은 직접 신청해요. 성적우수장학은 학교가 대상자를 골라요.',
      source: '$_kor/academics/scholarship-keyinformation.do',
      to: TipLink('/notices', '장학금 소식 보기', category: NoticeCategory.scholarship),
      onHome: true,
    ),
    FreshmanTip(
      title: '신입생 장학금',
      text: '2027학년도 신입생 장학금은 종류마다 대상과 기준이 달라요. 내가 해당하는지 원문에서 확인해 주세요.',
      source: '$_kor/academics/freshman-scholarship_2027.do',
    ),
    FreshmanTip(
      title: '장학금에 필요한 학점',
      text: '장학금을 신청하려면 한 학기에 15학점 이상 따는 것이 원칙이에요. 4학년은 10학점이에요. (2026학년도 2학기 수강편람)',
      source: _handbook,
    ),
  ]),
  TipGroup('비교과', [
    FreshmanTip(
      title: '두드림',
      text: '학점과 과제 부담 없이 참여하는 학교 프로그램을 모아 둔 곳이에요. 학번으로 로그인해요.',
      source: 'https://do.sejong.ac.kr/ko/intro',
      to: TipLink('/notices', '비교과 소식 보기', category: NoticeCategory.extracurricular),
      onHome: true,
    ),
    FreshmanTip(
      title: '마일리지 장학금',
      text: '두드림 프로그램을 마치면 마일리지가 쌓이고, 많이 모은 학생은 장학금을 받아요. 금액과 인원은 해마다 달라서 원문은 2026학년도 기준이에요.',
      source: 'https://do.sejong.ac.kr/ko/guide/notice/view/4852',
    ),
    FreshmanTip(
      title: '중앙동아리',
      text: '공연, 학술, 체육, 봉사, 문화, 종교 분과가 있어요. 동아리마다 하는 일과 방 위치를 볼 수 있어요.',
      source: '$_kor/unilife/clubs.do',
      to: TipLink('/clubs', '동아리 보기'),
    ),
  ]),
  TipGroup('시설', [
    FreshmanTip(
      title: '학술정보원(도서관)',
      text: '자유열람실은 24시간 열려 있어요. 학부생은 책을 10권까지 14일 동안 빌려요. 신입생은 도서관 홈페이지에서 이용자교육 영상을 보고 인증해야 빌릴 수 있어요.',
      source: '$_kor/unilife/library-info-center.do',
      to: TipLink('/classrooms', '빈 강의실 찾기'),
    ),
    FreshmanTip(
      title: '학생식당',
      text: '학생회관, 군자관, 진관홀에 있어요. 방학에는 운영 시간이 달라지는 곳이 있어요.',
      source: '$_kor/unilife/cafeteria-info.do',
      to: TipLink('/cafeteria', '오늘 메뉴 보기'),
    ),
    FreshmanTip(
      title: '보건실',
      text: '집현관 109A호예요. 간단한 약과 가벼운 상처 치료를 무료로 받을 수 있어요.',
      source: '$_kor/unilife/health-room.do',
      to: TipLink('/map?building=집현관', '지도에서 집현관 보기'),
    ),
    FreshmanTip(
      title: '학생생활상담소',
      text: '학생회관 310호예요. 세종대 학생이면 상담과 심리검사를 무료로 받을 수 있어요.',
      source: '$_kor/unilife/student-counseling.do',
      to: TipLink('/map?building=학생회관', '지도에서 학생회관 보기'),
    ),
  ]),
  TipGroup('학사 용어', [
    FreshmanTip(
      title: '학점',
      text: '수업을 들은 양이에요. 1학점은 한 학기에 15시간 이상의 수업이고, 과목 대부분은 3학점이에요.',
      source: '$_kor/academics/credit-system.do',
    ),
    FreshmanTip(title: '평점', text: '성적을 숫자로 바꾼 값이에요. A+는 4.5, B+는 3.5, F는 0이에요.', source: '$_kor/academics/grades.do'),
    FreshmanTip(title: '공통교양필수', text: '정해진 학년과 학기에 꼭 들어야 하는 교양 과목이에요.', source: '$_kor/academics/curriculum-guide.do'),
    FreshmanTip(title: '선이수과목', text: '먼저 들어야 하는 과목이에요. 미적분학2를 들으려면 미적분학1을 먼저 들어요.', source: _enroll),
    FreshmanTip(title: '재수강', text: 'C+ 이하를 받은 과목을 다시 듣는 거예요. 다시 들으면 A0까지 받을 수 있어요.', source: _handbook),
    FreshmanTip(title: '학사경고', text: '한 학기 평점 평균이 2.0보다 낮으면 받아요.', source: '$_kor/academics/grades.do'),
    FreshmanTip(
      title: '전공배정',
      text: '계열이나 학부로 입학한 학생이 전공을 정하는 절차예요. 1학년 2학기 12월에 신청해요.',
      source: '$_kor/academics/major-selection.do',
    ),
  ]),
];

/// 홈의 "챙길 일".
final homeFreshmanTips = [
  for (final group in [...freshmanStages, ...freshmanTopics])
    for (final tip in group.tips)
      if (tip.onHome) tip,
];
