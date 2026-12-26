/// 집현캠퍼스 연결. [passwordRequired]면 학교가 저장한 비밀번호를 거절해 모으기를 멈췄다.
/// [checkedAt]은 마지막으로 다 모은 때이고, 아직 한 번도 모으지 못했으면 null이다.
typedef CourseConnection = ({bool connected, bool passwordRequired, bool collecting, DateTime? checkedAt});

/// [term]은 "2026년 2학기" 같은 오늘의 학기다.
/// [hiddenInfo]는 과목에 보이지 않기로 한 정보다.
typedef MyCourses = ({int year, String term, Set<CourseInfo> hiddenInfo, List<Course> courses});

/// 과목 이름과 함께 보일 정보. 보이는 차례다.
enum CourseInfo { courseNumber, section, instructor }

/// [day]는 "월" 같은 요일, [start]는 "09:00" 꼴이다.
typedef CourseSlot = ({String day, String start});

class Course {
  const Course({
    required this.id,
    required this.name,
    required this.extracurricular,
    required this.slots,
    required this.newNotices,
    required this.newMaterials,
    required this.todos,
    required this.mutedKinds,
    required this.url,
    this.courseNumber,
    this.section,
    this.instructor,
    this.room,
  });

  final int id;
  final String name;

  /// 둘 다 있어야 과목 채팅방과 이어진다. 비교과는 둘 다 null이다.
  final String? courseNumber;
  final String? section;

  /// 모르거나 여러 명이면 null이다.
  final String? instructor;
  final bool extracurricular;
  final List<CourseSlot> slots;
  final String? room;
  final int newNotices;
  final int newMaterials;
  final int todos;

  /// 이 과목에서 끈 알림의 이름이다.
  final Set<String> mutedKinds;
  final String url;

  bool get hasNew => newNotices + newMaterials > 0;
}

enum CourseTaskKind { assignment, video }

class CourseTask {
  const CourseTask({
    required this.id,
    required this.courseId,
    required this.courseName,
    required this.kind,
    required this.title,
    required this.url,
    this.endsAt,
    this.done,
  });

  final String id;
  final int courseId;
  final String courseName;
  final CourseTaskKind kind;
  final String title;

  /// 마감을 정하지 않은 과제면 null이다.
  final DateTime? endsAt;

  /// 냈거나 다 봤는지. 집현캠퍼스가 알려 주지 않으면 null이다.
  final bool? done;
  final String url;

  bool get isOpen => done != true && (endsAt == null || endsAt!.isAfter(DateTime.now()));
}

/// 목록의 한 줄. 같은 과목에서 같은 때 끝나는 영상은 하나로 묶는다.
typedef CourseDue = ({CourseTask task, int count, DateTime endsAt});

/// 끝나는 때가 있는 [tasks]를 받은 차례대로 묶는다.
List<CourseDue> groupDues(List<CourseTask> tasks) {
  final dues = <Object, CourseDue>{};
  for (final task in tasks) {
    final endsAt = task.endsAt;
    if (endsAt == null || !task.isOpen) continue;
    final key = task.kind == CourseTaskKind.video ? (task.courseId, endsAt) : task.id;
    final before = dues[key];
    dues[key] = (task: before?.task ?? task, count: (before?.count ?? 0) + 1, endsAt: endsAt);
  }
  return [...dues.values];
}

enum CoursePostKind { notice, material }

class CoursePost {
  const CoursePost({
    required this.id,
    required this.courseId,
    required this.title,
    required this.unread,
    required this.readable,
    required this.url,
    this.postedOn,
  });

  final String id;
  final int courseId;
  final String title;

  /// 올린 날을 모르는 자료면 null이다.
  final DateTime? postedOn;
  final bool unread;

  /// 앱에서 내용을 볼 수 있다. 아니면 [url]을 연다.
  final bool readable;
  final String url;
}

typedef CourseDetail = ({
  Course course,
  Set<CourseInfo> hiddenInfo,
  List<CourseTask> todos,
  List<CoursePost> notices,
  int noticeCount,
  List<CoursePost> materials,
  int materialCount,
});

/// [content]는 태그를 뺀 글이다. 그림은 없고 [hasImages]로 알린다. [attachments]는 파일 이름이다.
typedef CoursePostDetail = ({
  CoursePost post,
  String courseName,
  DateTime? postedAt,
  String content,
  List<String> attachments,
  bool hasImages,
});

typedef CoursePosts = ({List<CoursePost> posts, int total});
