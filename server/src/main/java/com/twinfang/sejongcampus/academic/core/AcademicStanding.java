package com.twinfang.sejongcampus.academic.core;

import com.twinfang.sejongcampus.academic.core.AcademicData.CompletedCourse;
import java.math.BigDecimal;
import java.util.Set;
import java.util.stream.Collectors;
import java.util.stream.Stream;

// 지원 자격 판정에 쓰는 학교 기록이다. averageGrade는 전체 평점 평균, semester는 수강 중인 학기를 포함한 학기 수이고 모르면 null이다
public record AcademicStanding(BigDecimal averageGrade, Integer semester) {

  public static final AcademicStanding UNKNOWN = new AcademicStanding(null, null);

  private static final Set<String> REGULAR_TERM_CODES = Set.of("10", "20");

  public static AcademicStanding of(AcademicData data, Term now) {
    BigDecimal average = data.summary().averageGrade();
    // 아직 받은 성적이 없는 학생의 0점은 평점이 아니다
    return new AcademicStanding(average == null || average.signum() == 0 ? null : average, countSemesters(data, now));
  }

  // 휴학 중이거나 지난 학기에 받은 기록이면 지금 몇 학기째인지 알 수 없다
  private static Integer countSemesters(AcademicData data, Term now) {
    if (data.currentCourses().isEmpty() || data.currentTerm().compareTo(now) != 0) {
      return null;
    }
    // 학기 말에는 이번 학기가 이수한 과목에도 나올 수 있어 겹치지 않게 센다
    return Stream.concat(data.completedCourses().stream().map(CompletedCourse::term), Stream.of(data.currentTerm()))
        .filter(term -> REGULAR_TERM_CODES.contains(term.code()))
        .map(term -> term.year() + term.code())
        .collect(Collectors.toSet())
        .size();
  }
}
