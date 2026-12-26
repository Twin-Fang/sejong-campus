import '../../community/presentation/community_labels.dart' show ago;
import '../../me/domain/entities/timetable.dart' show weekdayNames;
import '../../notice/presentation/notice_labels.dart';
import '../../settings/domain/entities/notification_settings.dart';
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

extension CourseInfoLabel on CourseInfo {
  String get label => switch (this) {
    CourseInfo.courseNumber => '학수번호',
    CourseInfo.section => '분반',
    CourseInfo.instructor => '교수님 이름',
  };

  String? textOf(Course course) => switch (this) {
    CourseInfo.courseNumber => course.courseNumber,
    CourseInfo.section => course.section == null ? null : '${course.section}분반',
    CourseInfo.instructor => course.instructor == null ? null : '${course.instructor} 교수님',
  };
}

/// "새 공지 1개 · 할 일 2개". 새 소식이 없으면 빈 글이다.
String courseNewsText(Course course) => [
  if (course.newNotices > 0) '새 공지 ${course.newNotices}개',
  if (course.newMaterials > 0) '새 자료 ${course.newMaterials}개',
  if (course.todos > 0) '할 일 ${course.todos}개',
].join(' · ');

/// "009912 · 001분반 · 김세종 교수님". 모르는 것과 보이지 않기로 한 것은 뺀다.
String courseIdentityText(Course course, Set<CourseInfo> hidden) => [
  for (final info in CourseInfo.values)
    if (!hidden.contains(info)) ?info.textOf(course),
].join(' · ');

/// 두 줄이다: "009912 · 001분반 · 김세종 교수님", "화, 목 10:30 · 집현관 402호". 요일마다 시각이 다르면 "화 10:30, 목 13:00"이다.
String courseAboutText(Course course, Set<CourseInfo> hidden) {
  final slots = course.slots;
  final sameTime = slots.map((slot) => slot.start).toSet().length == 1;
  final place = [
    if (slots.isNotEmpty)
      sameTime
          ? '${slots.map((slot) => slot.day).join(', ')} ${slots.first.start}'
          : slots.map((slot) => '${slot.day} ${slot.start}').join(', '),
    ?course.room,
  ].join(' · ');
  return [courseIdentityText(course, hidden), place].where((line) => line.isNotEmpty).join('\n');
}

// 서버(NotificationDomain)의 이름이다
const courseDomainCode = 'COURSE';

/// 과목의 알림 종류. allowed는 모든 과목에 적용하는 설정이고, on은 이 과목에서도 켜져 있는지다.
typedef CourseAlarmKind = ({String code, String label, bool allowed, bool on});

List<CourseAlarmKind> courseAlarmKinds(NotificationSettings settings, Set<String> mutedKinds) => [
  for (final domain in settings.domains)
    if (domain.code == courseDomainCode)
      for (final kind in domain.kinds)
        (
          code: kind.code,
          label: kind.label,
          allowed: domain.enabled && kind.enabled,
          on: domain.enabled && kind.enabled && !mutedKinds.contains(kind.code),
        ),
];

/// "모두 받아요", "과제 마감만 받아요", "새 공지, 과제 마감 알림을 받아요", "받지 않아요".
String courseAlarmText(NotificationSettings settings, Set<String> mutedKinds) {
  final kinds = courseAlarmKinds(settings, mutedKinds);
  final labels = [
    for (final kind in kinds)
      if (kind.on) kind.label,
  ];
  if (labels.isEmpty) return '받지 않아요';
  if (labels.length == kinds.length) return '모두 받아요';
  return labels.length == 1 ? '${labels.single}만 받아요' : '${labels.join(', ')} 알림을 받아요';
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
