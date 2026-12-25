/// 1학년이 챙길 일 하나. 누르면 [source]의 원문을 연다.
typedef FreshmanTip = ({String title, String text, String source});

const _kor = 'https://www.sejong.ac.kr/kor';

/// 웹의 신입생 꿀팁(web/lib/freshman.ts)에서 해마다 바뀌지 않는 것만 골랐다. 고칠 때는 함께 고친다.
const freshmanTips = <FreshmanTip>[
  (
    title: '결석 횟수 챙기기',
    text: '한 과목 수업의 4분의 1 이상을 결석하면 FA를 받아요. 수업이 16번이면 4번부터예요.',
    source: '$_kor/intro/notice3.do?mode=view&articleNo=891086',
  ),
  (
    title: '학생증 만들기',
    text: '내국인은 KB스타뱅킹 앱에서, 외국인은 은행 지점에서 신청해요. 도서관에 들어가고 책을 빌릴 때 써요.',
    source: '$_kor/academics/student-id-issuance.do',
  ),
  (
    title: '졸업인증 미리 알아 두기',
    text: '2023학년도 이후 입학자는 영어, 고전독서, 소프트웨어코딩 가운데 2개 이상을 통과해야 해요. 학과마다 다를 수 있어요.',
    source: '$_kor/academics/graduation.do',
  ),
  (
    title: '두드림에서 프로그램 찾기',
    text: '학점과 과제 부담 없이 참여하는 학교 프로그램을 모아 둔 곳이에요. 학번으로 로그인해요.',
    source: 'https://do.sejong.ac.kr/ko/intro',
  ),
  (
    title: '신청해야 받는 장학금 확인하기',
    text: '국가장학금, 국가근로, 어학우수장학은 직접 신청해요.',
    source: '$_kor/academics/scholarship-keyinformation.do',
  ),
  (title: '와이파이 연결하기', text: '학번과 학사정보시스템 비밀번호로 연결해요.', source: '$_kor/unilife/wifi-guide.do'),
];
