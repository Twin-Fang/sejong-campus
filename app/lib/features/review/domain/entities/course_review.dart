import '../../../timetable/domain/entities/timetable.dart' show Term;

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

/// 조모임 양. 이름은 서버 값의 소문자다.
enum Teamwork {
  none('없어요'),
  medium('보통이에요'),
  high('많아요');

  const Teamwork(this.label);

  final String label;
}

/// 성적을 주는 정도. 이름은 서버 값의 소문자다.
enum Grading {
  generous('너그러워요'),
  medium('보통이에요'),
  strict('깐깐해요');

  const Grading(this.label);

  final String label;
}

/// 출석을 확인하는 방법. 이름은 서버 값(ROLL_CALL)을 낙타 표기로 바꾼 것이다.
enum Attendance {
  mixed('여러 방법으로 확인해요'),
  rollCall('이름을 불러요'),
  assignedSeat('자리로 확인해요'),
  electronic('전자 출결이에요'),
  none('반영하지 않아요');

  const Attendance(this.label);

  final String label;
}

String termLabel(Term term) => '${term.year}년 ${term.name}';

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

/// 한 강의의 강의평을 모은 요약. 값은 모두 고른 사람 수다.
class CourseSummary {
  const CourseSummary({
    required this.reviewCount,
    required this.ratings,
    required this.workload,
    required this.teamwork,
    required this.grading,
    required this.attendance,
    required this.exam,
  });

  final int reviewCount;

  /// 점수(1~5)마다의 수.
  final Map<int, int> ratings;
  final Map<Workload, int> workload;
  final Map<Teamwork, int> teamwork;
  final Map<Grading, int> grading;
  final Map<Attendance, int> attendance;
  final Map<ExamStyle, int> exam;

  /// 서버의 평균은 소수 첫째 자리까지라 점수별 수로 다시 센다.
  double get average => ratings.entries.fold(0, (sum, it) => sum + it.key * it.value) / reviewCount;
}

/// 쓰거나 고칠 때 보내는 내용. 조모임, 성적, 출결, 수강 학기는 고르지 않았으면 null이다.
class ReviewDraft {
  const ReviewDraft({
    required this.courseNumber,
    required this.instructor,
    required this.rating,
    required this.workload,
    required this.exam,
    required this.content,
    this.teamwork,
    this.grading,
    this.attendance,
    this.term,
  });

  final String courseNumber;
  final String instructor;
  final int rating;
  final Workload workload;
  final ExamStyle exam;
  final String content;
  final Teamwork? teamwork;
  final Grading? grading;
  final Attendance? attendance;
  final Term? term;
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
    super.teamwork,
    super.grading,
    super.attendance,
    super.term,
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
          teamwork: teamwork,
          grading: grading,
          attendance: attendance,
          term: term,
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
    this.term,
  });

  final String courseNumber;
  final String name;
  final String termName;
  final bool reviewed;

  /// 미리 골라 둘 수강 학기.
  final Term? term;
}

class WritableCourses {
  const WritableCourses({required this.received, required this.courses, this.terms = const []});

  /// 학교에서 성적과 시간표를 받았는지.
  final bool received;
  final List<WritableCourse> courses;

  /// 고를 수 있는 수강 학기. 최근부터다.
  final List<Term> terms;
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
