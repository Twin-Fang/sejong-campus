import 'dart:math';

import '../../timetable/domain/entities/timetable.dart';

// 수강신청 연습의 가상 경쟁. 순서와 숫자는 웹의 web/lib/registration.ts와 같다.
// 모두 앱 안에서 계산하고 학교에는 아무것도 보내지 않는다. 시간은 신청이 열린 때부터의 초다.
const countdownSeconds = 5;

const _opensAt = Duration(hours: 10);
const _queueBase = 124, _queuePerSecond = 500, _servedPerSecond = 395;
const generalDepartment = '대양휴머니티칼리지';

// 교양은 여러 학과가 함께 신청해서 먼저 찬다
const _generalClosesAt = 16.0, _majorClosesAt = 40.0;
const _closesJitter = 0.25;

// 개설 강의 자료에 정원이 없어 정한 연습용 값이다
const _capacity = 40;
const maxCredits = 18;

typedef Subject = ({Lecture lecture, double closesAt});

enum Outcome { success, full, wrongCode, already }

/// [dropped]는 신청했다가 삭제한 것이다. 성공으로 세지 않고 다시 신청할 수 있다.
typedef Attempt = ({String key, Outcome outcome, double startedAt, double endedAt, bool dropped});

typedef PracticeResult = ({double searchedAt, double waited, double finishedAt, List<Attempt> attempts});

bool isGeneral(Lecture lecture) => lecture.department == generalDepartment;

/// 과목마다 자리가 차는 시각. 연습할 때마다 조금씩 달라진다.
List<Subject> toSubjects(List<Lecture> lectures) {
  final random = Random();
  return [
    for (final lecture in lectures)
      (
        lecture: lecture,
        closesAt:
            (isGeneral(lecture) ? _generalClosesAt : _majorClosesAt) *
            (1 + _closesJitter * (random.nextDouble() * 2 - 1)),
      ),
  ];
}

/// 검색을 늦게 누를수록 앞에 선 사람이 많다.
({int ahead, double seconds}) queueAt(double searchedAt) {
  final ahead = (_queueBase + searchedAt * _queuePerSecond).round();
  return (ahead: ahead, seconds: max(1, ahead / _servedPerSecond));
}

/// 연습용 시계. 09:59:55에서 시작해 10:00:00에 열린다.
String clockText(double now) {
  final time = _opensAt + Duration(seconds: now.floor());
  String two(int value) => '$value'.padLeft(2, '0');
  return '${two(time.inHours)}:${two(time.inMinutes % 60)}:${two(time.inSeconds % 60)}';
}

String newCode() => '${1000 + Random().nextInt(9000)}';

Outcome judge(Subject subject, double at, {required bool codeMatched, required List<Attempt> attempts}) {
  if (!codeMatched) return Outcome.wrongCode;
  if (takenKeys(attempts).contains(subject.lecture.key)) return Outcome.already;
  return at < subject.closesAt ? Outcome.success : Outcome.full;
}

/// 지금 신청되어 있는 과목.
Set<String> takenKeys(List<Attempt> attempts) => {
  for (final it in attempts)
    if (isTaken(it)) it.key,
};

bool isTaken(Attempt attempt) => attempt.outcome == Outcome.success && !attempt.dropped;

/// 신청한 과목을 삭제한다.
List<Attempt> dropTaken(List<Attempt> attempts, String key) => [
  for (final it in attempts)
    if (it.key == key && isTaken(it))
      (key: it.key, outcome: it.outcome, startedAt: it.startedAt, endedAt: it.endedAt, dropped: true)
    else
      it,
];

/// 모든 과목이 신청됐거나 여석이 없는 것을 확인했는지.
bool isSettled(List<Subject> subjects, List<Attempt> attempts) => subjects.every(
  (subject) => attempts.any((it) => it.key == subject.lecture.key && (isTaken(it) || it.outcome == Outcome.full)),
);

/// 수강인원 창의 숫자. 마감 시각에 가까워질수록 자리가 줄어든다.
({int enrolled, int left}) seatsAt(Subject subject, double now) {
  final left = max(0, (_capacity * (1 - now / subject.closesAt)).ceil());
  return (enrolled: _capacity - left, left: left);
}

/// 다음에 무엇을 줄이면 좋을지 한 문장으로.
String adviceOf(PracticeResult result) {
  final attempts = result.attempts;
  int count(Outcome outcome) => attempts.where((it) => it.outcome == outcome).length;
  if (count(Outcome.wrongCode) > 1) return '코드를 여러 번 틀렸어요. 조금 천천히 보고 한 번에 맞히는 편이 빨라요.';
  if (result.searchedAt > 1.5) return '열리자마자 검색을 누르면 앞에 서는 사람이 크게 줄어요.';
  if (count(Outcome.full) > 0) return '먼저 차는 교양 과목부터 신청해 보세요.';
  final spent = attempts.fold(0.0, (sum, it) => sum + it.endedAt - it.startedAt);
  return spent / max(1, attempts.length) > 6 ? '확인 창이 뜨는 순서를 익히면 과목마다 걸리는 시간이 줄어요.' : '잘했어요. 이 속도면 실제 신청도 해볼 만해요.';
}
