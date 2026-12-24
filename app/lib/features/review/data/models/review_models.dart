import '../../domain/entities/course_review.dart';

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
  likeCount: json['likeCount'] as int,
  liked: json['liked'] as bool,
  mine: json['mine'] as bool,
  hidden: json['hidden'] as bool,
);

Map<String, dynamic> reviewDraftToJson(ReviewDraft draft) => {
  'courseNumber': draft.courseNumber,
  'instructor': draft.instructor,
  'rating': draft.rating,
  'workload': draft.workload.name.toUpperCase(),
  'exam': draft.exam.name.toUpperCase(),
  'content': draft.content,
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
      ),
  ],
);
