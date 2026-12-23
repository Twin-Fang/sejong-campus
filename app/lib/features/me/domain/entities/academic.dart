/// 학사정보시스템에서 받은 본인의 성적과 시간표. 동의했지만 아직 받지 못했으면 [result]가 null이다.
class Academic {
  const Academic({required this.consented, this.result});

  final bool consented;
  final AcademicResult? result;
}

class AcademicResult {
  const AcademicResult({
    required this.averageGrade,
    required this.majorAverageGrade,
    required this.earnedCredits,
    required this.majorCredits,
    required this.generalCredits,
    required this.semesters,
    required this.currentTerm,
    required this.currentCourses,
    required this.graduation,
    required this.fetchedAt,
  });

  final num? averageGrade;
  final num? majorAverageGrade;
  final num? earnedCredits;
  final num? majorCredits;
  final num? generalCredits;

  /// 최근 학기부터다.
  final List<Semester> semesters;
  final Term currentTerm;
  final List<CurrentCourse> currentCourses;

  /// 졸업 요건을 받지 못했으면 null이다.
  final Graduation? graduation;
  final DateTime fetchedAt;
}

typedef Term = ({int year, String name});

/// 학점이 빈 과목은 [credits]가 null이다.
typedef CompletedCourse = ({String name, String category, num? credits, String grade});

typedef Semester = ({Term term, num? averageGrade, num credits, List<CompletedCourse> courses});

/// [day]는 "월" 같은 요일, [start]와 [end]는 "09:00" 꼴이다.
typedef Slot = ({String day, String start, String end, String? room});

/// 시간이 정해지지 않은 강의는 [slots]가 비어 있다.
typedef CurrentCourse = ({String name, num? credits, List<Slot> slots});

typedef Graduation = ({
  List<CreditRequirement> credits,
  List<({String name, String status})> certifications,
  List<RequiredGroup> requiredGroups,
});

typedef CreditRequirement = ({String name, num required, num earned, num lacking});

enum CourseState { done, taking, notTaken }

/// [courses] 가운데 [requiredCount]개를 들어야 한다.
typedef RequiredGroup = ({String category, int requiredCount, List<RequiredCourse> courses});

typedef RequiredCourse = ({String courseNumber, String name, CourseState state});

/// AI가 졸업까지 남은 요건을 보고 정리한 할 일. 할 일이 없으면 [steps]가 비어 있다.
typedef GraduationPlan = ({String headline, List<({String title, String reason})> steps});

/// 개설 강의의 분반 하나. [schedule]은 "월수09:00-10:30"처럼 학교가 적은 글이고, 정해지지 않은 값은 null이다.
typedef OfferedSection = ({String section, String department, String? schedule, String? instructor});

/// 아직 듣지 않은 필수과목 가운데 다음 학기에 열리는 것. [courses]의 열쇠는 학수번호다.
/// 다음 학기 강의를 아직 받지 못했으면 [term]이 null이다.
typedef NextCourses = ({Term? term, Map<String, List<OfferedSection>> courses});
