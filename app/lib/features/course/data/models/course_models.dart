import '../../domain/entities/course.dart';

DateTime? _time(Object? value) => value == null ? null : DateTime.parse(value as String);

List<T> _list<T>(Object? rows, T Function(Map<String, dynamic> json) read) => [
  for (final row in (rows! as List).cast<Map<String, dynamic>>()) read(row),
];

/// 서버의 EcampusConnectionResponse.
CourseConnection connectionFromJson(Map<String, dynamic> json) => (
  connected: json['connected'] as bool,
  passwordRequired: json['passwordRequired'] as bool,
  collecting: json['collecting'] as bool,
  checkedAt: _time(json['checkedAt']),
);

/// 서버의 EcampusCoursesResponse.
MyCourses coursesFromJson(Map<String, dynamic> json) {
  final term = json['term'] as Map<String, dynamic>;
  return (
    year: term['year'] as int,
    term: term['name'] as String,
    hiddenInfo: hiddenInfoFromJson(json),
    courses: _list(json['courses'], _courseFromJson),
  );
}

// 서버(EcampusCourseInfo)의 이름이다
const courseInfoCodes = {
  CourseInfo.courseNumber: 'COURSE_NUMBER',
  CourseInfo.section: 'SECTION',
  CourseInfo.instructor: 'INSTRUCTOR',
};

Set<CourseInfo> hiddenInfoFromJson(Map<String, dynamic> json) {
  final hidden = json['hiddenInfo'] as List;
  return {
    for (final MapEntry(:key, :value) in courseInfoCodes.entries)
      if (hidden.contains(value)) key,
  };
}

Set<String> mutedKindsFromJson(Map<String, dynamic> json) => {...(json['mutedKinds'] as List).cast<String>()};

Course _courseFromJson(Map<String, dynamic> json) => Course(
  id: json['id'] as int,
  name: json['name'] as String,
  courseNumber: json['courseNumber'] as String?,
  section: json['section'] as String?,
  instructor: json['instructor'] as String?,
  extracurricular: json['extracurricular'] as bool,
  slots: _list(json['slots'], (slot) => (day: slot['day'] as String, start: slot['start'] as String)),
  room: json['room'] as String?,
  newNotices: json['newNoticeCount'] as int,
  newMaterials: json['newMaterialCount'] as int,
  todos: json['todoCount'] as int,
  mutedKinds: mutedKindsFromJson(json),
  url: json['url'] as String,
);

List<CourseTask> tasksFromJson(Object? rows) => _list(rows, _taskFromJson);

/// 서버의 EcampusTaskResponse.
CourseTask _taskFromJson(Map<String, dynamic> json) => CourseTask(
  id: json['id'] as String,
  courseId: json['courseId'] as int,
  courseName: json['courseName'] as String,
  kind: json['kind'] == 'VIDEO' ? CourseTaskKind.video : CourseTaskKind.assignment,
  title: json['title'] as String,
  endsAt: _time(json['endsAt']),
  done: json['done'] as bool?,
  url: json['url'] as String,
);

/// 서버의 EcampusPostResponse.
CoursePost _postFromJson(Map<String, dynamic> json) => CoursePost(
  id: json['id'] as String,
  courseId: json['courseId'] as int,
  title: json['title'] as String,
  postedOn: _time(json['postedOn']),
  unread: json['unread'] as bool,
  readable: json['readable'] as bool,
  url: json['url'] as String,
);

/// 서버의 EcampusCourseDetailResponse.
CourseDetail courseDetailFromJson(Map<String, dynamic> json) => (
  course: _courseFromJson(json['course'] as Map<String, dynamic>),
  hiddenInfo: hiddenInfoFromJson(json),
  todos: tasksFromJson(json['todos']),
  notices: _list(json['notices'], _postFromJson),
  noticeCount: json['noticeCount'] as int,
  materials: _list(json['materials'], _postFromJson),
  materialCount: json['materialCount'] as int,
);

CoursePosts postPageFromJson(Map<String, dynamic> json) => (
  posts: _list(json['content'], _postFromJson),
  total: (json['page'] as Map<String, dynamic>)['totalElements'] as int,
);

/// 서버의 EcampusPostDetailResponse.
CoursePostDetail postDetailFromJson(Map<String, dynamic> json) => (
  post: _postFromJson(json['post'] as Map<String, dynamic>),
  courseName: json['courseName'] as String,
  postedAt: _time(json['postedAt']),
  content: json['content'] as String,
  attachments: (json['attachments'] as List).cast<String>(),
  hasImages: json['hasImages'] as bool,
);
