import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../timetable/presentation/providers/timetables_provider.dart';
import '../../../timetable/timetable_providers.dart';
import '../../domain/entities/course_review.dart';
import '../../domain/repositories/review_repository.dart';
import '../../review_providers.dart';

/// 첫 쪽을 받고 [loadMore]로 이어 붙인다.
abstract class PagedNotifier<T> extends AsyncNotifier<Paged<T>> {
  bool _loadingMore = false;

  Future<Paged<T>> fetch(ReviewRepository repository, int page);

  @override
  Future<Paged<T>> build() {
    ref.watch(sessionTokenProvider);
    return fetch(ref.watch(reviewRepositoryProvider), 0);
  }

  /// 실패하면 AppException을 던지고 보던 목록은 둔다.
  Future<void> loadMore() async {
    final now = state.value;
    if (now == null || !now.hasMore || _loadingMore) return;
    _loadingMore = true;
    try {
      final next = await fetch(ref.read(reviewRepositoryProvider), now.loadedPages);
      // 받는 사이에 목록을 새로 받았으면 버린다
      if (ref.mounted && !state.isLoading && identical(state.value, now)) state = AsyncData(now.append(next));
    } finally {
      _loadingMore = false;
    }
  }
}

mixin _ShowsLiked on PagedNotifier<CourseReview> {
  void showLiked(String id, bool liked) {
    final now = state.value;
    if (now == null) return;
    state = AsyncData(now.withItems([for (final it in now.items) it.id == id ? it.withLiked(liked) : it]));
  }
}

/// 검색어별 강의 목록.
final reviewedCoursesProvider = AsyncNotifierProvider.autoDispose
    .family<ReviewedCoursesNotifier, Paged<ReviewedCourse>, String>(ReviewedCoursesNotifier.new);

class ReviewedCoursesNotifier extends PagedNotifier<ReviewedCourse> {
  ReviewedCoursesNotifier(this.query);

  final String query;

  @override
  Future<Paged<ReviewedCourse>> fetch(ReviewRepository repository, int page) =>
      repository.searchCourses(query, page: page);
}

typedef CourseKey = ({String courseNumber, String instructor});

/// 한 강의의 강의평. 좋아요가 많은 글부터다.
final courseReviewsProvider = AsyncNotifierProvider.autoDispose
    .family<CourseReviewsNotifier, Paged<CourseReview>, CourseKey>(CourseReviewsNotifier.new);

class CourseReviewsNotifier extends PagedNotifier<CourseReview> with _ShowsLiked {
  CourseReviewsNotifier(this.course);

  final CourseKey course;

  @override
  Future<Paged<CourseReview>> fetch(ReviewRepository repository, int page) =>
      repository.getReviews(course.courseNumber, course.instructor, page: page);

  /// 순서가 바뀌지 않게 다시 받지 않고 그 글만 바꾼다.
  Future<void> setLiked(String id, bool liked) async {
    await ref.read(reviewRepositoryProvider).setLiked(id, liked: liked);
    if (!ref.mounted) return;
    showLiked(id, liked);
    if (ref.exists(recentReviewsProvider)) ref.read(recentReviewsProvider.notifier).showLiked(id, liked);
  }
}

/// 모든 강의의 최근 강의평. 커뮤니티 첫 화면도 쓴다.
final recentReviewsProvider = AsyncNotifierProvider.autoDispose<RecentReviewsNotifier, Paged<CourseReview>>(
  RecentReviewsNotifier.new,
);

class RecentReviewsNotifier extends PagedNotifier<CourseReview> with _ShowsLiked {
  @override
  Future<Paged<CourseReview>> fetch(ReviewRepository repository, int page) => repository.getRecent(page: page);
}

final courseSummaryProvider = FutureProvider.autoDispose.family<CourseSummary, CourseKey>((ref, course) {
  ref.watch(sessionTokenProvider);
  return ref.watch(reviewRepositoryProvider).getSummary(course.courseNumber, course.instructor);
});

final courseOverviewProvider = FutureProvider.autoDispose.family<String?, String>((ref, courseNumber) {
  ref.watch(sessionTokenProvider);
  return ref.watch(reviewRepositoryProvider).getOverview(courseNumber);
});

final myReviewsProvider = FutureProvider.autoDispose<List<CourseReview>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(reviewRepositoryProvider).getMine();
});

final writableCoursesProvider = FutureProvider.autoDispose<WritableCourses>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(reviewRepositoryProvider).getWritable();
});

/// 강의평이 없어 이름을 모르는 과목의 이름. 내가 들은 과목에서 찾고, 없으면 개설 강의에서 찾는다.
final courseNameProvider = FutureProvider.autoDispose.family<String?, String>((ref, courseNumber) async {
  final timetables = ref.watch(timetableRepositoryProvider);
  final taken = await ref.watch(writableCoursesProvider.future);
  for (final course in taken.courses) {
    if (course.courseNumber == courseNumber) return course.name;
  }
  final terms = (await ref.watch(timetablesProvider.future)).terms;
  final found = await Future.wait([for (final term in terms) timetables.searchLectures(term, courseNumber)]);
  return found.expand((it) => it.lectures).where((it) => it.courseNumber == courseNumber).firstOrNull?.name;
});

final instructorsProvider = FutureProvider.autoDispose.family<List<String>, String>((ref, courseNumber) {
  ref.watch(sessionTokenProvider);
  return ref.watch(reviewRepositoryProvider).getInstructors(courseNumber);
});

/// 쓰거나 고치거나 지운 뒤에 다시 받는다. 쓰거나 지우면 크레딧도 바뀐다.
void invalidateReviews(ProviderContainer container) => container
  ..invalidate(reviewedCoursesProvider)
  ..invalidate(courseReviewsProvider)
  ..invalidate(courseSummaryProvider)
  ..invalidate(recentReviewsProvider)
  ..invalidate(myReviewsProvider)
  ..invalidate(writableCoursesProvider)
  ..invalidate(meProvider);
