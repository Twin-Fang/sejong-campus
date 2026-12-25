import '../../community/presentation/community_labels.dart' show ago;
import '../../me/domain/entities/timetable.dart' show weekdayNames;
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/course.dart';

const taskIconPath =
    'M9 5H6.500a1 1 0 0 0-1 1v13a1 1 0 0 0 1 1h11a1 1 0 0 0 1-1V6a1 1 0 0 0-1-1H15M9 3.500h6v3.500H9ZM9 13l2.200 2.200L15.200 11';
const videoIconPath = 'M7.500 5v14L18.500 12Z';

extension CourseTaskKindLabel on CourseTaskKind {
  String get label => this == CourseTaskKind.video ? '영상' : '과제';
  String get doneLabel => this == CourseTaskKind.video ? '다 봤어요' : '냈어요';
  String get iconPath => this == CourseTaskKind.video ? videoIconPath : taskIconPath;
}

extension CoursePostKindLabel on CoursePostKind {
  String get label => this == CoursePostKind.notice ? '공지' : '자료';
}

/// "12월 4일 (금) 23:59".
String dueTimeText(DateTime at) {
  final seoul = seoulTime(at);
  return '${monthDay(seoul)} (${weekdayNames[seoul.weekday % 7]}) ${clockText(at)}';
}

/// "오늘 23:59까지예요", "내일까지예요", "3일 남았어요".
String dueLeftText(DateTime at) => switch (daysLeft(seoulTime(at))) {
  0 => '오늘 ${clockText(at)}까지예요',
  1 => '내일까지예요',
  _ => leftLabel(seoulTime(at)),
};

/// 오늘이나 내일 끝난다. 색으로 짚는다.
bool isDueSoon(DateTime at) => daysLeft(seoulTime(at)) <= 1;

String dueTitle(CourseDue due) => due.count == 1 ? due.task.title : '${due.task.title} 외 ${due.count - 1}개';

/// "데이터구조 · 영상 · 12월 4일 (금) 23:59". 오늘 끝나는 것은 앞에 시각이 있어 뺀다.
String dueAboutText(CourseDue due) =>
    [due.task.courseName, due.task.kind.label, if (!isToday(due.endsAt)) dueTimeText(due.endsAt)].join(' · ');

/// "새 공지 1개 · 할 일 2개".
String courseNewsText(Course course) {
  final news = [
    if (course.newNotices > 0) '새 공지 ${course.newNotices}개',
    if (course.newMaterials > 0) '새 자료 ${course.newMaterials}개',
    if (course.todos > 0) '할 일 ${course.todos}개',
  ];
  return news.isEmpty ? '새 소식이 오면 알려 드려요' : news.join(' · ');
}

/// "001분반 · 화, 목 10:30 · 집현관 402호". 요일마다 시각이 다르면 "화 10:30, 목 13:00"이다.
String? courseAboutText(Course course) {
  final slots = course.slots;
  final sameTime = slots.map((slot) => slot.start).toSet().length == 1;
  final about = [
    if (course.section case final section?) '$section분반',
    if (slots.isNotEmpty)
      sameTime
          ? '${slots.map((slot) => slot.day).join(', ')} ${slots.first.start}'
          : slots.map((slot) => '${slot.day} ${slot.start}').join(', '),
    ?course.room,
  ];
  return about.isEmpty ? null : about.join(' · ');
}

/// 올린 날.
String? postDayText(CoursePost post) => switch (post.postedOn) {
  null => null,
  final day when daysLeft(day) == 0 => '오늘',
  final day => monthDay(day),
};

/// "10분 전에 확인했어요".
String checkedText(DateTime at) {
  final text = ago(at);
  return text == '방금' ? '방금 확인했어요' : '$text에 확인했어요';
}
