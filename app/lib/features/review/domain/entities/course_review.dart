/// 과제 양. 이름은 서버 값의 소문자다.
enum Workload {
  low('적어요'),
  medium('보통이에요'),
  high('많아요');

  const Workload(this.label);

  final String label;
}

/// 시험 횟수. 이름은 서버 값의 소문자다.
enum ExamStyle {
  none('없어요'),
  once('한 번'),
  twice('두 번'),
  more('세 번 이상');

  const ExamStyle(this.label);

  final String label;
}

/// 강의평이 있는 강의(과목과 교수).
class ReviewedCourse {
  const ReviewedCourse({
    required this.courseNumber,
    required this.courseName,
    required this.instructor,
    required this.averageRating,
    required this.reviewCount,
  });

  final String courseNumber;
  final String courseName;
  final String instructor;
  final double averageRating;
  final int reviewCount;
}

/// 쓰거나 고칠 때 보내는 내용.
class ReviewDraft {
  const ReviewDraft({
    required this.courseNumber,
    required this.instructor,
    required this.rating,
    required this.workload,
    required this.exam,
    required this.content,
  });

  final String courseNumber;
  final String instructor;
  final int rating;
  final Workload workload;
  final ExamStyle exam;
  final String content;
}

/// 강의평 하나. 익명이라 쓴 사람은 없고 내 글인지만 안다.
class CourseReview extends ReviewDraft {
  const CourseReview({
    required super.courseNumber,
    required super.instructor,
    required super.rating,
    required super.workload,
    required super.exam,
    required super.content,
    required this.id,
    required this.courseName,
    required this.likeCount,
    required this.liked,
    required this.mine,
    required this.hidden,
  });

  final String id;
  final String courseName;
  final int likeCount;
  final bool liked;
  final bool mine;

  /// 신고를 확인한 운영자가 숨겼다. 쓴 사람에게만 내려온다.
  final bool hidden;

  CourseReview withLiked(bool value) => value == liked
      ? this
      : CourseReview(
          courseNumber: courseNumber,
          instructor: instructor,
          rating: rating,
          workload: workload,
          exam: exam,
          content: content,
          id: id,
          courseName: courseName,
          likeCount: likeCount + (value ? 1 : -1),
          liked: value,
          mine: mine,
          hidden: hidden,
        );
}

/// 내가 들은 과목.
class WritableCourse {
  const WritableCourse({
    required this.courseNumber,
    required this.name,
    required this.termName,
    required this.reviewed,
  });

  final String courseNumber;
  final String name;
  final String termName;
  final bool reviewed;
}

class WritableCourses {
  const WritableCourses({required this.received, required this.courses});

  /// 학교에서 성적과 시간표를 받았는지.
  final bool received;
  final List<WritableCourse> courses;
}

/// 이어 받는 목록.
class Paged<T> {
  const Paged({required this.items, required this.total, required this.totalPages, this.loadedPages = 1});

  final List<T> items;
  final int total;
  final int totalPages;
  final int loadedPages;

  bool get hasMore => loadedPages < totalPages;

  Paged<T> append(Paged<T> next) => Paged(
    items: [...items, ...next.items],
    total: next.total,
    totalPages: next.totalPages,
    loadedPages: loadedPages + 1,
  );

  Paged<T> withItems(List<T> value) =>
      Paged(items: value, total: total, totalPages: totalPages, loadedPages: loadedPages);
}
