import '../../../auth/domain/entities/avatar.dart';

/// 도는 기록. 답이 없으면 [limitAt]에서 끝난다.
typedef StudyRunning = ({String id, DateTime startedAt, DateTime limitAt});

/// 서버의 [now]에 본 지금 상태. [today]는 새벽 5시에 바뀌는 날짜이고, [todaySeconds]에는 도는 기록의 [now]까지가 들어 있다.
/// [left]는 오늘 마지막 기록이 다른 앱을 써서 멈췄을 때만 있다.
typedef StudyStatus = ({
  DateTime now,
  StudyRunning? running,
  int todaySeconds,
  DateTime today,
  ({DateTime endedAt, int seconds})? left,
});

/// 공부한 기록 하나. 도는 중이면 [endedAt]이 null이다. 다른 앱을 써서 멈췄으면 [hasLeft]다.
typedef StudySession = ({String id, DateTime startedAt, DateTime? endedAt, int seconds, bool hasLeft});

/// 한 달이나 한 주의 기록. [days]에는 공부한 날만 있고, 새벽 5시를 넘긴 기록은 두 날에 나뉘어 있다.
typedef StudyRecords = ({Map<DateTime, int> days, List<StudySession> sessions});

enum StudyPeriod {
  day('일간'),
  week('주간'),
  month('월간');

  const StudyPeriod(this.label);

  final String label;

  String get code => name.toUpperCase();
}

/// 학생 순위의 범위. 서버의 scope와 같다.
enum StudyScope {
  friend,
  major,
  grade,
  all;

  String get code => name.toUpperCase();
}

/// 묶음끼리 견주는 순위의 묶음. 서버의 by와 같다.
enum StudyGroupBy {
  major('학과'),
  grade('학년');

  const StudyGroupBy(this.label);

  final String label;

  String get code => name.toUpperCase();
}

typedef StudyRankEntry = ({
  int rank,
  String name,
  String admissionYear,
  String? major,
  ProfileFace face,
  bool isMine,
  int seconds,
});

/// 학생 순위. 참여하지 않았으면 [entries]가 비고 [me]가 null이다. 관리자가 뺐거나 아직 0초여도 [me]가 null이다.
typedef StudyRanking = ({
  bool isJoined,
  bool isExcluded,
  String? myMajor,
  String? myGrade,
  List<StudyRankEntry> entries,
  StudyRankEntry? me,
});

/// 순위에 들지 못한 묶음은 [rank]가 null이다.
typedef StudyGroupEntry = ({int? rank, String name, int averageSeconds, int studentCount, bool isMine});

/// 학과끼리, 학년끼리 순위. 공부한 학생이 [requiredCount]명 이상인 묶음만 [entries]에 있다.
typedef StudyGroupRanking = ({int requiredCount, List<StudyGroupEntry> entries, StudyGroupEntry? mine});

const _dayStartHour = 5;

/// 서울의 날짜 [day]가 시작하는 새벽 5시.
DateTime studyDayStart(DateTime day) => DateTime.utc(day.year, day.month, day.day, _dayStartHour - 9);

DateTime addDays(DateTime day, int count) => DateTime.utc(day.year, day.month, day.day + count);

/// 오늘 공부한 시간. [status]를 받은 뒤로 흐른 만큼 더하고, 새벽 5시를 넘기면 새 날의 것만 센다.
int todaySecondsAt(StudyStatus status, DateTime now) {
  final running = status.running, nextDay = studyDayStart(addDays(status.today, 1));
  if (running == null) return status.todaySeconds;
  if (now.isBefore(nextDay)) return status.todaySeconds + now.difference(status.now).inSeconds;
  return now.difference(running.startedAt.isAfter(nextDay) ? running.startedAt : nextDay).inSeconds;
}

/// 기록에서 서울의 날짜 [day]에 든 만큼. 그날의 것이 아니면 null이다. 이날 아직 도는 중이면 끝이 null이다.
({DateTime start, DateTime? end, int seconds})? partOfDay(StudySession session, DateTime day) {
  final dayStart = studyDayStart(day), dayEnd = studyDayStart(addDays(day, 1));
  final end = session.endedAt ?? session.startedAt.add(Duration(seconds: session.seconds));
  final from = session.startedAt.isBefore(dayStart) ? dayStart : session.startedAt;
  final to = end.isAfter(dayEnd) ? dayEnd : end;
  if (!to.isAfter(from)) return null;
  final isRunning = session.endedAt == null && to == end;
  return (start: from, end: isRunning ? null : to, seconds: to.difference(from).inSeconds);
}

/// 순위에 내 지금 시간([mine])을 넣고 다시 줄을 세운다. 0초면 뺀다.
List<StudyRankEntry> rankWithMine(List<StudyRankEntry> entries, StudyRankEntry mine) {
  final all = [...entries.where((it) => !it.isMine), if (mine.seconds > 0) mine]
    ..sort((a, b) => b.seconds.compareTo(a.seconds));
  return [
    for (final it in all)
      (
        rank: 1 + all.where((other) => other.seconds > it.seconds).length,
        name: it.name,
        admissionYear: it.admissionYear,
        major: it.major,
        face: it.face,
        isMine: it.isMine,
        seconds: it.seconds,
      ),
  ];
}
