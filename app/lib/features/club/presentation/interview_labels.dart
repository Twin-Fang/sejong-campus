import '../../meet/presentation/meet_labels.dart' show fullDay;
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/club.dart';
import '../domain/entities/club_office.dart';
import 'club_labels.dart';

String slotDay(DateTime at) => fullDay(seoulTime(at).toIso8601String().substring(0, 10));

/// "1월 12일 (화) 18:40".
String interviewTime(DateTime at) => '${slotDay(at)} ${clockText(at)}';

/// 하루씩 묶은 면접 시간.
Map<String, List<DateTime>> byDay(Iterable<DateTime> slots) {
  final days = <String, List<DateTime>>{};
  for (final slot in slots) {
    days.putIfAbsent(slotDay(slot), () => []).add(slot);
  }
  return days;
}

bool isActive(RecruitApplication it) => !it.withdrawn && it.resultSentAt == null;

/// 면접할 차례인 지원자.
bool isInterviewee(RecruitProcess process, RecruitApplication it) =>
    isActive(it) &&
    (process == RecruitProcess.interview || process == RecruitProcess.documentInterview && it.documentPassed);

bool isDocument(RecruitProcess process, RecruitApplication it) => isActive(it) && !isInterviewee(process, it);

bool isChangeWaiting(InterviewState it) => it.changeReason != null && !it.changeKept;

List<RecruitApplication> seatedAt(Iterable<RecruitApplication> people, DateTime slot) => [
  for (final it in people)
    if (!it.withdrawn && (it.interview.at?.isAtSameMomentAs(slot) ?? false)) it,
];

/// 운영진이 처음 볼 단계. 앞 단계에 남은 사람이 있어도 뒤로 넘어갈 수 있어 지금 가장 바쁜 단계를 고른다.
int currentStep(RecruitApplications found) {
  final process = found.process, waiting = found.applications.where((it) => isInterviewee(process, it));
  if (found.applications.isNotEmpty && !found.applications.any(isActive)) return process.steps.length - 1;
  if (waiting.isEmpty) return 0;
  if (process == RecruitProcess.interview &&
      !waiting.any((it) => it.interview.available != null || it.interview.at != null)) {
    return 0;
  }
  final isPlanned = waiting.every((it) => it.interview.sent || it.interview.at == null);
  return isPlanned && waiting.any((it) => it.interview.sent) ? 2 : 1;
}

/// 뽑기 시작해서 뽑는 방식을 바꿀 수 없는지.
bool isSelecting(RecruitApplications found) =>
    found.interview != null || found.applications.any((it) => it.documentPassed || it.resultSentAt != null);

int answeredCount(Iterable<RecruitApplication> people) => people.where((it) => it.interview.available != null).length;

/// 관리 첫 화면에 적는 지금 할 일.
String nextTask(RecruitApplications found) {
  final waiting = found.applications.where((it) => isInterviewee(found.process, it)).toList();
  final documents = found.applications.where((it) => isDocument(found.process, it) && it.decision == null).length;
  final changes = waiting.where((it) => isChangeWaiting(it.interview)).length;
  final open = waiting.where((it) => !it.interview.sent).toList();
  final undecided = waiting.where((it) => it.decision == null).length;
  if (changes > 0) return '면접 시간을 바꿔 달라는 학생이 $changes명 있어요';
  if (documents > 0) return '새 지원서 $documents개를 확인해 주세요';
  if (waiting.isNotEmpty && found.interview == null) return '면접 시간을 열어 주세요';
  if (open.isNotEmpty) return '${open.length}명 중 ${answeredCount(open)}명이 되는 시간을 골랐어요';
  return undecided > 0 ? '$undecided명의 최종 결과를 정해 주세요' : '정한 결과를 보내 주세요';
}

/// 시간을 정하지 못한 까닭.
String unplacedReason(InterviewState it) => switch (it.available) {
  null => '답하기 전이에요',
  [] => it.note ?? '맞는 시간이 없어요',
  _ => '고른 시간이 모두 찼어요',
};

/// 목록에 적는 지원서의 상태.
String applicationState(RecruitApplication it) {
  if (it.withdrawn) return '지원을 포기했어요';
  if (it.documentPassed && it.resultSentAt == null) return '서류에 합격했어요';
  final decision = it.decision;
  if (decision == null) return '정하기 전이에요';
  return '${decision.label} · ${it.resultSentAt == null ? '보내기 전이에요' : '결과를 보냈어요'}';
}

/// 내 지원서 목록에 적는 지금 상태.
({String label, bool isTodo}) myRecruitState(MyRecruit it) {
  if (it.withdrawn) return (label: '지원을 포기했어요', isTodo: false);
  if (it.result != null) return (label: resultLabel(it.result), isTodo: it.result == RecruitDecision.accepted);
  if (it.answerNeeded) return (label: '면접할 수 있는 시간을 골라 주세요', isTodo: true);
  if (it.interviewAt case final at?) return (label: '면접은 ${interviewTime(at)}이에요', isTodo: true);
  return (label: it.documentPassed ? '서류에 합격했어요. 면접 시간을 정하고 있어요' : resultLabel(null), isTodo: false);
}

int _minuteOf(String time) => int.parse(time.substring(0, 2)) * 60 + int.parse(time.substring(3));

/// 하루에 열리는 면접 수.
int slotCount(InterviewWindow it, int minutes) => (_minuteOf(it.endsTime) - _minuteOf(it.startsTime)) ~/ minutes;

/// 하루의 첫 면접이 시작하는 때.
DateTime startOf(InterviewWindow it) => DateTime.utc(
  it.day.year,
  it.day.month,
  it.day.day,
).add(Duration(minutes: _minuteOf(it.startsTime))).subtract(const Duration(hours: 9));
