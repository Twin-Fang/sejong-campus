/// 시간표를 짤 수 있는 학기.
typedef Term = ({int year, String code, String name});

/// [day]는 "월" 같은 요일, [start]와 [end]는 "09:00" 꼴이라 글자 순서가 시간 순서와 같다.
typedef LectureSlot = ({String day, String start, String end});

/// 개설 강의 하나. 정해지지 않은 교수와 강의실은 빈 글자이고, 시간이 정해지지 않았으면 [slots]가 비어 있다.
typedef Lecture = ({
  String key,
  String courseNumber,
  String section,
  String name,
  String category,
  num credits,
  String department,
  String instructor,
  String room,
  List<LectureSlot> slots,
});

/// [main]은 그 학기의 대표 시간표인지다. 수업 알림은 대표 시간표로만 온다.
/// [missingCount]는 저장한 뒤 학교의 개설 강의에서 사라진 강의의 수다.
typedef Timetable = ({
  String id,
  int year,
  String termCode,
  String name,
  List<Lecture> lectures,
  int missingCount,
  bool main,
});

/// 앞의 [openTermCount]개(다음 학기, 이번 학기)만 새로 짤 수 있다. 그 뒤는 시간표가 남아 있는 지난 학기다.
const openTermCount = 2;

/// 지금 수업하는 학기인지. 다음 학기 시간표에 오늘을 표시하면 헷갈린다.
bool isRunning(int year, String termCode) {
  final now = DateTime.now();
  return year == now.year && (termCode == '10' ? now.month >= 3 && now.month <= 6 : now.month >= 9);
}

/// 지금 출석할 수 있는 수업. [until]부터는 출석할 수 없다.
typedef Attending = ({String name, DateTime until});

/// 학기는 다음 학기부터 온다. [attending]은 대표 시간표의 수업이고, 지금 출석할 수업이 없으면 null이다.
typedef Timetables = ({List<Term> terms, List<Timetable> timetables, Attending? attending});

/// 과목의 교수 한 명에게 달린 강의평.
typedef CourseRating = ({String courseNumber, String instructor, num averageRating, int reviewCount});

/// [lectures]는 앞의 일부이고 [total]은 찾은 강의 전체의 수다.
typedef LectureSearchResult = ({int total, List<Lecture> lectures, List<CourseRating> reviews});

/// 월수 09:00~10:30처럼 시간이 같은 요일을 묶는다.
String timeText(List<LectureSlot> slots) {
  final days = <String, String>{};
  for (final slot in slots) {
    final time = '${slot.start}~${slot.end}';
    days[time] = '${days[time] ?? ''}${slot.day}';
  }
  if (days.isEmpty) return '시간 미정';
  return [for (final MapEntry(key: time, value: day) in days.entries) '$day $time'].join(', ');
}

/// 넣으려는 강의와 함께 들을 수 없는 이유. 없으면 null이다. 서버도 같은 기준으로 막는다.
String? conflictOf(Lecture lecture, List<Lecture> chosen) {
  final others = chosen.where((other) => other.key != lecture.key);
  if (others.any((other) => other.courseNumber == lecture.courseNumber)) return '이미 넣은 과목이에요';
  bool overlaps(LectureSlot a, LectureSlot b) =>
      a.day == b.day && a.start.compareTo(b.end) < 0 && b.start.compareTo(a.end) < 0;
  for (final other in others) {
    if (other.slots.any((a) => lecture.slots.any((b) => overlaps(a, b)))) return '${other.name} 시간과 겹쳐요';
  }
  return null;
}
