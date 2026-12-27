import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/course_review.dart';
import '../../domain/repositories/review_repository.dart';
import '../datasources/review_remote_data_source.dart';
import '../models/review_models.dart';

class ReviewRepositoryImpl implements ReviewRepository {
  const ReviewRepositoryImpl(this._remote);

  final ReviewRemoteDataSource _remote;

  @override
  Future<Paged<ReviewedCourse>> searchCourses(String query, {required int page}) =>
      guardRequest(() async => pagedFromJson(await _remote.searchCourses(query, page), reviewedCourseFromJson));

  @override
  Future<Paged<CourseReview>> getReviews(String courseNumber, String instructor, {required int page}) => guardRequest(
    () async => pagedFromJson(await _remote.getReviews(courseNumber, instructor, page), courseReviewFromJson),
  );

  @override
  Future<CourseSummary> getSummary(String courseNumber, String instructor) =>
      guardRequest(() async => courseSummaryFromJson(await _remote.getSummary(courseNumber, instructor)));

  @override
  Future<Paged<CourseReview>> getRecent({required int page}) =>
      guardRequest(() async => pagedFromJson(await _remote.getRecent(page), courseReviewFromJson));

  @override
  Future<String?> getOverview(String courseNumber) =>
      guardRequest(() async => (await _remote.getOverview(courseNumber))['overview'] as String?);

  @override
  Future<List<CourseReview>> getMine() => guardRequest(
    () async => [for (final row in await _remote.getMine()) courseReviewFromJson(row as Map<String, dynamic>)],
  );

  @override
  Future<WritableCourses> getWritable() =>
      guardRequest(() async => writableCoursesFromJson(await _remote.getWritable()));

  @override
  Future<List<String>> getInstructors(String courseNumber) =>
      guardRequest(() async => (await _remote.getInstructors(courseNumber)).cast<String>());

  @override
  Future<void> create(ReviewDraft draft) => guardRequest(() => _remote.create(reviewDraftToJson(draft)));

  @override
  Future<void> update(String id, ReviewDraft draft) => guardRequest(() => _remote.update(id, reviewDraftToJson(draft)));

  @override
  Future<void> delete(String id) => guardRequest(() => _remote.delete(id));

  @override
  Future<void> setLiked(String id, {required bool liked}) =>
      guardRequest(() => liked ? _remote.like(id) : _remote.unlike(id));

  @override
  Future<void> report(String id, String reason) => guardRequest(() => _remote.report(id, reason));
}
