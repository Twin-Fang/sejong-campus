// 가입 첫 화면과 동의 내용에 적는 글. web/lib/profileItems.ts와 같다. 항목의 키는 서버의 PortalProfile.CONSENT_ITEMS다.

/// 가입 첫 화면에 먼저 보이는 좋은 점.
const benefits = [
  (
    iconPath: 'M6.5 16.5V11a5.5 5.5 0 0 1 11 0v5.5l1.5 1.5H5ZM10.5 20.5h3',
    title: '나에게 맞는 소식을 골라 드려요',
    about: '학과와 학년에 맞는 공지를 먼저 보여 드려요.',
  ),
  (
    iconPath:
        'M6 6h12a1.5 1.5 0 0 1 1.5 1.5v10A1.5 1.5 0 0 1 18 19H6a1.5 1.5 0 0 1-1.5-1.5v-10'
        'A1.5 1.5 0 0 1 6 6ZM8.5 4v4M15.5 4v4M4.5 11h15',
    title: '졸업까지 남은 것을 알려 드려요',
    about: '시간표와 졸업 요건을 한곳에서 봐요.',
  ),
  (
    iconPath: 'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z',
    title: '궁금한 것을 바로 물어봐요',
    about: '학교 생활에 대한 질문에 AI가 답해요.',
  ),
];

const _names = {
  'studentId': '학번',
  'name': '이름',
  'major': '학과',
  'grade': '학년',
  'enrollmentStatus': '재학 상태',
  'password': '학교 포털 비밀번호(암호화)',
  'competency': '두드림 역량 점수',
  'academic': '성적, 시간표, 졸업 요건',
  'questionHistory': '질문과 답변',
};

const _uses = [
  (title: '맞춤 소식', keys: ['studentId', 'name', 'major', 'grade', 'enrollmentStatus']),
  (title: '학교와 연결 유지', keys: ['password']),
  (title: '학업 정보 보기', keys: ['academic']),
  (title: '역량 비교', keys: ['competency']),
  (title: '지난 질문 다시 보기', keys: ['questionHistory']),
];

// 외부 AI로 보내는 것은 워커(ai.py)가 Claude에 보내는 학생 정보가 바뀌면 함께 고친다
const consentNotes = [
  (title: '보관 기간', about: '탈퇴하면 바로 지워요. 비밀번호는 학교가 받아 주지 않을 때도 바로 지워요.'),
  (
    title: '외국으로 보내는 정보',
    about:
        '답변과 추천을 만들 때 질문, 학과, 하고 싶은 일, 남은 졸업 요건을 Anthropic(미국)에 보내요. '
        '보통 30일 안에 지워지고, 이용 정책을 어긴 글은 더 오래 남을 수 있어요.',
  ),
  (title: '동의하지 않으면', about: '동의하지 않을 수 있어요. 대신 가입할 수 없어요.'),
];

/// 서버가 보낸 항목을 쓰는 곳끼리 묶는다. 표에 없는 키도 키 그대로 적는다(저장하는 것을 숨기지 않는다).
List<({String title, String detail})> consentUses(List<String> items) {
  final rest = items.where((item) => !_uses.any((use) => use.keys.contains(item))).toList();
  return [
    for (final use in [..._uses, (title: '그 밖의 정보', keys: rest)])
      if (use.keys.any(items.contains))
        (title: use.title, detail: use.keys.where(items.contains).map((key) => _names[key] ?? key).join(', ')),
  ];
}
