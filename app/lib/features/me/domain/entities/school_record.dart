import 'academic.dart';

/// 학교에서 바로 읽은 등록금과 장학금. 서버에 저장하지 않는다. [semesters]는 최근 학기부터다.
typedef SchoolFinance = ({int scholarshipTotal, List<FinanceSemester> semesters});

/// 등록 내역이 없는 학기에 장학금만 받았으면 [payment]가 null이다.
typedef FinanceSemester = ({Term term, Payment? payment, List<Scholarship> scholarships});

/// [deducted]는 등록금에서 미리 뺀 장학금이고, 나눠 냈으면 고지한 [billed]와 낸 [paid]가 다르다.
typedef Payment = ({int tuition, int deducted, int billed, int paid});

/// [source]는 "교내", [method]는 "사전감면"처럼 학교가 적은 글이다.
typedef Scholarship = ({String name, String source, String method, int amount, DateTime? paidOn});

/// 학교에서 바로 읽은 이번 학기 성적. 성적 조회 기간이 아니면 [open]이 false이고 [courses]가 비어 있다.
/// [averageGrade]와 [earnedCredits]는 공개된 과목 [countedCourses]개로 계산한 값이고, 평점이 있는 과목이 없으면 [averageGrade]가 null이다.
typedef CurrentGrades = ({
  bool open,
  Term? term,
  DateTime? to,
  num? averageGrade,
  num earnedCredits,
  int countedCourses,
  List<GradedCourse> courses,
});

enum GradeState { posted, notPosted, evaluationRequired }

/// posted가 아니면 [grade]와 [score]가 null이고 [items]가 비어 있다.
typedef GradedCourse = ({
  String name,
  String category,
  num? credits,
  GradeState state,
  String? grade,
  num? score,
  List<ScoreItem> items,
});

/// [score]는 100점 만점이고 [weight]는 총점에 들어가는 비율(%)이다.
typedef ScoreItem = ({String name, num weight, num? score});
