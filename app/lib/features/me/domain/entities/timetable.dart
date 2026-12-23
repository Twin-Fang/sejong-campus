import 'academic.dart';

/// 시간표의 수업 하나.
typedef Lesson = ({String name, String day, String start, String end, String? room});

/// 학사일정 한 줄. [from]은 "2026-12-22" 꼴이다.
typedef CalendarRow = ({String title, String from});

const weekdayNames = '일월화수목금토';

/// "10:30"을 10.5로.
double hoursOf(String time) {
  final [hour, minute] = time.split(':').map(int.parse).toList();
  return hour + minute / 60;
}

List<Lesson> lessonsOf(List<CurrentCourse> courses) => [
  for (final course in courses)
    for (final slot in course.slots)
      (name: course.name, day: slot.day, start: slot.start, end: slot.end, room: slot.room),
];

/// 오늘까지 있었던 방학 시작과 개강 가운데 나중 것이 방학 시작이면 방학이다. 일정이 없으면 학기 중으로 본다.
bool onVacation(List<CalendarRow> rows, DateTime now) {
  final today = now.toIso8601String().substring(0, 10);
  final marks = [
    for (final row in rows)
      if (row.from.compareTo(today) <= 0 && RegExp('방학 시작|학기 개강').hasMatch(row.title)) row,
  ]..sort((a, b) => a.from.compareTo(b.from));
  return marks.isNotEmpty && marks.last.title.contains('방학 시작');
}

/// 지금 듣거나 곧 들을 수업. 오늘 남은 수업이 없으면 다음 수업이 있는 날의 첫 수업이다. 시간이 정해진 강의가 없으면 null.
({String label, Lesson lesson, bool today})? nextClass(List<CurrentCourse> courses, DateTime now) {
  final lessons = lessonsOf(courses);
  List<Lesson> on(int offset) => [
    for (final lesson in lessons)
      if (lesson.day == weekdayNames[(now.weekday + offset) % 7]) lesson,
  ]..sort((a, b) => hoursOf(a.start).compareTo(hoursOf(b.start)));

  final clock = now.hour + now.minute / 60;
  final today = on(0);
  for (final lesson in today) {
    if (hoursOf(lesson.end) > clock) {
      return (label: hoursOf(lesson.start) <= clock ? '지금 수업 중이에요' : '다음 수업', lesson: lesson, today: true);
    }
  }
  // 한 주에 한 번뿐인 수업이 오늘 끝났으면 다음 주 같은 요일이라 7까지 본다
  for (var offset = 1; offset <= 7; offset++) {
    final later = on(offset);
    if (later.isNotEmpty) {
      return (label: today.isEmpty ? '오늘은 수업이 없어요' : '오늘 수업이 끝났어요', lesson: later.first, today: false);
    }
  }
  return null;
}
