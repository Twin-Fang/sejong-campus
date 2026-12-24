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

typedef Subject = ({Lecture lecture, double closesAt});

enum Outcome { success, full, wrongCode, already }

typedef Attempt = ({String key, Outcome outcome, double startedAt, double endedAt});

/// [refreshed]는 재조회한 뒤 다시 접속대기한 시간이다.
typedef PracticeResult = ({
  double searchedAt,
  double waited,
  double refreshed,
  double finishedAt,
  List<Attempt> attempts,
});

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
  if (attempts.any((it) => it.key == subject.lecture.key && it.outcome == Outcome.success)) return Outcome.already;
  return at < subject.closesAt ? Outcome.success : Outcome.full;
}

/// 다음에 무엇을 줄이면 좋을지 한 문장으로.
String adviceOf(PracticeResult result) {
  final attempts = result.attempts;
  int count(Outcome outcome) => attempts.where((it) => it.outcome == outcome).length;
  if (count(Outcome.wrongCode) > 1) return '코드를 여러 번 틀렸어요. 조금 천천히 보고 한 번에 맞히는 편이 빨라요.';
  if (result.searchedAt > 1.5) return '열리자마자 검색을 누르면 앞에 서는 사람이 크게 줄어요.';
  if (result.refreshed > 0) return '신청한 뒤 재조회 창에서 취소를 누르면 기다리지 않고 다음 과목을 신청할 수 있어요.';
  if (count(Outcome.full) > 0) return '먼저 차는 교양 과목부터 신청해 보세요.';
  final spent = attempts.fold(0.0, (sum, it) => sum + it.endedAt - it.startedAt);
  return spent / max(1, attempts.length) > 6 ? '확인 창이 뜨는 순서를 익히면 과목마다 걸리는 시간이 줄어요.' : '잘했어요. 이 속도면 실제 신청도 해볼 만해요.';
}
