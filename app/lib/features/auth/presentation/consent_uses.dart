// 동의 화면에 적는 글. web/lib/profileItems.ts와 같다. 항목의 키는 서버의 PortalProfile.CONSENT_ITEMS다.
typedef ConsentUse = ({String iconPath, String title, String detail});

const _names = {
  'studentId': '학번',
  'name': '이름',
  'major': '학과',
  'grade': '학년',
  'enrollmentStatus': '재학 상태',
  'password': '비밀번호(암호화해서 보관)',
  'competency': '역량 점수',
  'academic': '성적, 시간표, 졸업 요건',
  'questionHistory': '질문과 답변',
};

const _uses = [
  (
    iconPath: 'M6.5 16.5V11a5.5 5.5 0 0 1 11 0v5.5l1.5 1.5H5ZM10.5 20.5h3',
    title: '나에게 맞는 소식을 골라요',
    from: '학교 포털의',
    keys: ['studentId', 'name', 'major', 'grade', 'enrollmentStatus'],
  ),
  (
    iconPath: 'M6.5 20V5a1 1 0 0 1 1-1h9a1 1 0 0 1 1 1v15M4 20h16M14 12v.1',
    title: '학교와 연결이 끊기면 다시 이어요',
    from: '학교 포털의',
    keys: ['password'],
  ),
  (
    iconPath:
        'M6 6h12a1.5 1.5 0 0 1 1.5 1.5v10A1.5 1.5 0 0 1 18 19H6a1.5 1.5 0 0 1-1.5-1.5v-10'
        'A1.5 1.5 0 0 1 6 6ZM8.5 4v4M15.5 4v4M4.5 11h15',
    title: '내 성적과 졸업 요건을 보여 줘요',
    from: '학사정보시스템의',
    keys: ['academic'],
  ),
  (iconPath: 'M6 19v-6M12 19V5M18 19V9', title: '내 역량 점수를 비교해요', from: '두드림의', keys: ['competency']),
  (
    iconPath: 'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z',
    title: '지난 질문을 다시 보여 줘요',
    from: '앞으로 남길',
    keys: ['questionHistory'],
  ),
];

// 외부 AI로 보내는 것. 워커(ai.py)가 Claude에 보내는 학생 정보가 바뀌면 이 글도 고친다
const _aiUse = (
  iconPath: 'M5 12h14M13 6l6 6-6 6',
  title: '답변과 추천을 만들 때 AI에 보내요',
  detail: '질문, 학과, 하고 싶은 일, 남은 졸업 요건을 Anthropic에 보내요. 보통 30일 안에 지워지고, 이용 정책을 어긴 글은 더 오래 남을 수 있어요.',
);

/// 서버가 보낸 항목을 쓰는 곳끼리 묶는다. 표에 없는 키도 키 그대로 적는다(저장하는 것을 숨기지 않는다).
List<ConsentUse> consentUses(List<String> items) {
  String names(Iterable<String> keys) => keys.map((key) => _names[key] ?? key).join(', ');
  final rest = items.where((item) => !_uses.any((use) => use.keys.contains(item))).toList();
  return [
    for (final use in _uses)
      if (use.keys.any(items.contains))
        (iconPath: use.iconPath, title: use.title, detail: '${use.from} ${names(use.keys.where(items.contains))}'),
    if (rest.isNotEmpty) (iconPath: 'M5 7h14M5 12h14M5 17h14', title: '이 정보도 저장해요', detail: names(rest)),
    _aiUse,
  ];
}
