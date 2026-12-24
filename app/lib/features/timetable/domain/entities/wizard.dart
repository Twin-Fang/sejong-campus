import 'timetable.dart';

/// 수업을 넣지 않을 시간. [day]가 null이면 매일이다.
typedef WizardBlock = ({String? day, String start, String end});

/// 시간표에 바라는 것. [avoidBackToBack]만 되도록 지키고 나머지는 꼭 지킨다.
class WizardCondition {
  const WizardCondition({
    this.freeDays = const [],
    this.startAfter,
    this.endBefore,
    this.blocks = const [],
    this.minCredits = 12,
    this.maxCredits = 18,
    this.excludeOnline = false,
    this.avoidBackToBack = false,
    this.excludeInstructors = const [],
  });

  final List<String> freeDays;
  final String? startAfter;
  final String? endBefore;
  final List<WizardBlock> blocks;
  final int minCredits;
  final int maxCredits;
  final bool excludeOnline;
  final bool avoidBackToBack;
  final List<String> excludeInstructors;

  static const WizardBlock lunch = (day: null, start: '12:00', end: '13:00');

  /// [startAfter]와 [endBefore]는 null로도 바꿀 수 있게 함수로 받는다.
  WizardCondition copyWith({
    List<String>? freeDays,
    String? Function()? startAfter,
    String? Function()? endBefore,
    List<WizardBlock>? blocks,
    int? minCredits,
    int? maxCredits,
    bool? excludeOnline,
    bool? avoidBackToBack,
    List<String>? excludeInstructors,
  }) => WizardCondition(
    freeDays: freeDays ?? this.freeDays,
    startAfter: startAfter == null ? this.startAfter : startAfter(),
    endBefore: endBefore == null ? this.endBefore : endBefore(),
    blocks: blocks ?? this.blocks,
    minCredits: minCredits ?? this.minCredits,
    maxCredits: maxCredits ?? this.maxCredits,
    excludeOnline: excludeOnline ?? this.excludeOnline,
    avoidBackToBack: avoidBackToBack ?? this.avoidBackToBack,
    excludeInstructors: excludeInstructors ?? this.excludeInstructors,
  );

  /// 고른 조건의 이름과 그 조건만 뺀 나머지. 화면에서 칩 하나가 된다.
  List<({String label, WizardCondition without})> get chips => [
    for (final day in freeDays) (label: '$day요일 비우기', without: copyWith(freeDays: _without(freeDays, day))),
    if (startAfter != null) (label: '$startAfter 이후 시작', without: copyWith(startAfter: () => null)),
    if (endBefore != null) (label: '$endBefore 전에 끝', without: copyWith(endBefore: () => null)),
    for (final block in blocks) (label: _blockLabel(block), without: copyWith(blocks: _without(blocks, block))),
    if (avoidBackToBack) (label: '연강 줄이기', without: copyWith(avoidBackToBack: false)),
    if (excludeOnline) (label: '온라인 강의 빼기', without: copyWith(excludeOnline: false)),
    for (final name in excludeInstructors)
      (label: '$name 교수님 빼기', without: copyWith(excludeInstructors: _without(excludeInstructors, name))),
  ];

  static String _blockLabel(WizardBlock block) {
    if (block == lunch) return '점심시간 비우기';
    final day = block.day == null ? '매일' : '${block.day}요일';
    return block.end == '24:00' ? '$day ${block.start} 전에 끝' : '$day ${block.start}~${block.end} 비우기';
  }

  static List<T> _without<T>(List<T> values, T value) => [
    for (final it in values)
      if (it != value) it,
  ];
}

typedef WizardCourse = ({String courseNumber, String name, num credits, String reason});

/// [known]은 내 입학년도와 학과의 수강편람 자료가 있는지, [verified]는 성적으로 들은 과목을 뺐는지,
/// [scheduled]는 시간이 정해진 강의가 절반을 넘는지다. [price]는 글로 한 번 적는 값이다.
typedef WizardStart = ({
  int grade,
  bool known,
  bool verified,
  bool scheduled,
  int price,
  List<WizardCourse> required,
  List<WizardCourse> suggested,
});

/// 글에서 읽은 조건. [unsupported]는 학교 자료로 알 수 없어 지키지 못하는 말이다.
typedef WizardWish = ({
  WizardCondition condition,
  List<WizardCourse> add,
  List<String> remove,
  List<String> unsupported,
});

typedef WizardPlan = ({
  List<Lecture> lectures,
  num credits,
  String title,
  String description,
  String? firstClass,
  num? rating,
});

/// [plans]가 비면 [problems]에 만들 수 없는 까닭이 있다.
typedef WizardPlans = ({List<WizardPlan> plans, List<String> problems});
