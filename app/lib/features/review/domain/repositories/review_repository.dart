import '../entities/course_review.dart';

/// 실패하면 AppException을 던진다. [page]는 0부터다.
abstract interface class ReviewRepository {
  /// [query]가 비어 있으면 최근에 강의평이 올라온 강의부터다.
  Future<Paged<ReviewedCourse>> searchCourses(String query, {required int page});

  Future<Paged<CourseReview>> getReviews(String courseNumber, String instructor, {required int page});

  Future<CourseSummary> getSummary(String courseNumber, String instructor);

  /// 최근에 올라온 강의평부터다.
  Future<Paged<CourseReview>> getRecent({required int page});

  /// 학교 교과과정에 적힌 과목 개요. 없으면 null이다.
  Future<String?> getOverview(String courseNumber);

  Future<List<CourseReview>> getMine();

  Future<WritableCourses> getWritable();

  /// 학교에서 받지 못했으면 비어 있다.
  Future<List<String>> getInstructors(String courseNumber);

  Future<void> create(ReviewDraft draft);

  Future<void> update(String id, ReviewDraft draft);

  Future<void> delete(String id);

  Future<void> setLiked(String id, {required bool liked});

  Future<void> report(String id, String reason);
}
