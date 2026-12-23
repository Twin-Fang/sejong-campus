/// 서버가 서울 시각으로 정한 모집 상태. [unknown]은 접수 기간을 원문에서 읽지 못한 모집이다.
enum RecruitmentState { open, notYet, closed, unknown }

/// 대학원의 모집 하나. 원문에서 읽지 못한 날짜는 null이다.
class Recruitment {
  const Recruitment({
    required this.name,
    required this.state,
    this.applyStart,
    this.applyEnd,
    this.applyEndTime,
    this.examDate,
    this.resultDate,
  });

  final String name;
  final RecruitmentState state;
  final DateTime? applyStart;
  final DateTime? applyEnd;
  final String? applyEndTime;
  final DateTime? examDate;
  final DateTime? resultDate;
}

/// 대학원 하나. 아직 읽지 못한 대학원은 [introduction], 주소, [checkedAt]이 null이다.
class GraduateSchool {
  const GraduateSchool({
    required this.name,
    required this.departments,
    required this.recruitments,
    this.introduction,
    this.introductionUrl,
    this.admissionUrl,
    this.checkedAt,
  });

  final String name;
  final String? introduction;
  final List<String> departments;
  final String? introductionUrl;
  final String? admissionUrl;
  final List<Recruitment> recruitments;
  final DateTime? checkedAt;
}
