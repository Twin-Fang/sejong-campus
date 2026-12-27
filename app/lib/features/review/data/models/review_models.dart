import '../../../timetable/domain/entities/timetable.dart' show Term;
import '../../domain/entities/course_review.dart';

/// 서버 값. 예: rollCall은 ROLL_CALL이다.
String _codeOf(Enum value) => value.name.replaceAllMapped(RegExp('[A-Z]'), (it) => '_${it[0]}').toUpperCase();

/// 이전 서버에는 없는 칸이라 없으면 null이다.
T? _pick<T extends Enum>(List<T> values, Object? code) => values.where((it) => _codeOf(it) == code).firstOrNull;

Term? _termFromJson(Object? json) => switch (json) {
  {'year': final int year, 'code': final String code, 'name': final String name} => (
    year: year,
    code: code,
    name: name,
  ),
  _ => null,
};

CourseSummary courseSummaryFromJson(Map<String, dynamic> json) {
  Map<T, int> counts<T extends Enum>(String key, List<T> values) {
    final found = json[key] as Map<String, dynamic>;
    return {for (final it in values) it: found[_codeOf(it)] as int? ?? 0};
  }

  final ratings = json['ratings'] as Map<String, dynamic>;
  return CourseSummary(
    reviewCount: json['reviewCount'] as int,
    ratings: {for (var score = 5; score > 0; score--) score: ratings['$score'] as int? ?? 0},
    workload: counts('workload', Workload.values),
    teamwork: counts('teamwork', Teamwork.values),
    grading: counts('grading', Grading.values),
    attendance: counts('attendance', Attendance.values),
    exam: counts('exam', ExamStyle.values),
  );
}

/// 서버의 PagedModel: {content, page: {totalElements, totalPages}}.
Paged<T> pagedFromJson<T>(Map<String, dynamic> json, T Function(Map<String, dynamic> row) item) {
  final page = json['page'] as Map<String, dynamic>;
  return Paged(
    items: [for (final row in json['content'] as List<dynamic>) item(row as Map<String, dynamic>)],
    total: page['totalElements'] as int,
    totalPages: page['totalPages'] as int,
  );
}

ReviewedCourse reviewedCourseFromJson(Map<String, dynamic> json) => ReviewedCourse(
  courseNumber: json['courseNumber'] as String,
  courseName: json['courseName'] as String,
  instructor: json['instructor'] as String,
  averageRating: (json['averageRating'] as num).toDouble(),
  reviewCount: json['reviewCount'] as int,
);

CourseReview courseReviewFromJson(Map<String, dynamic> json) => CourseReview(
  id: json['id'] as String,
  courseNumber: json['courseNumber'] as String,
  courseName: json['courseName'] as String,
  instructor: json['instructor'] as String,
  rating: json['rating'] as int,
  workload: Workload.values.byName((json['workload'] as String).toLowerCase()),
  exam: ExamStyle.values.byName((json['exam'] as String).toLowerCase()),
  content: json['content'] as String,
  teamwork: _pick(Teamwork.values, json['teamwork']),
  grading: _pick(Grading.values, json['grading']),
  attendance: _pick(Attendance.values, json['attendance']),
  term: _termFromJson(json['term']),
  likeCount: json['likeCount'] as int,
  liked: json['liked'] as bool,
  mine: json['mine'] as bool,
  hidden: json['hidden'] as bool,
);

Map<String, dynamic> reviewDraftToJson(ReviewDraft draft) => {
  'courseNumber': draft.courseNumber,
  'instructor': draft.instructor,
  'rating': draft.rating,
  'workload': _codeOf(draft.workload),
  'exam': _codeOf(draft.exam),
  'content': draft.content,
  // 빼면 서버가 전에 고른 것을 그대로 두어, 고르지 않은 것은 null로 보낸다
  'teamwork': draft.teamwork == null ? null : _codeOf(draft.teamwork!),
  'grading': draft.grading == null ? null : _codeOf(draft.grading!),
  'attendance': draft.attendance == null ? null : _codeOf(draft.attendance!),
  'term': draft.term == null ? null : {'year': draft.term!.year, 'code': draft.term!.code},
};

WritableCourses writableCoursesFromJson(Map<String, dynamic> json) => WritableCourses(
  received: json['received'] as bool,
  courses: [
    for (final row in (json['courses'] as List<dynamic>).cast<Map<String, dynamic>>())
      WritableCourse(
        courseNumber: row['courseNumber'] as String,
        name: row['name'] as String,
        termName: row['termName'] as String,
        reviewed: row['reviewed'] as bool,
        term: _termFromJson(row['term']),
      ),
  ],
  terms: [for (final row in json['terms'] as List<dynamic>? ?? const []) ?_termFromJson(row)],
);
