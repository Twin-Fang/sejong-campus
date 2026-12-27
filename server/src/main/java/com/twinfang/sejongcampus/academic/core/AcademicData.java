package com.twinfang.sejongcampus.academic.core;

import com.fasterxml.jackson.annotation.JsonIgnore;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;
import java.util.Set;

// 학사정보시스템에서 받은 본인의 성적과 이번 학기 수강 내역. 졸업 요건을 받지 못했으면 graduation이 null이다
public record AcademicData(
    Summary summary, List<CompletedCourse> completedCourses, Term currentTerm, List<CurrentCourse> currentCourses, Graduation graduation) {

  private static final Set<String> NOT_EARNED = Set.of("F", "FA", "NP");
  // 평점 평균에는 F를 넣고 P와 NP를 뺀다
  private static final Set<String> UNGRADED = Set.of("P", "NP");

  // 평점이 있는 과목이 없으면 null이다
  public static BigDecimal averageGrade(List<CompletedCourse> courses) {
    List<CompletedCourse> graded = courses.stream()
        .filter(course -> !UNGRADED.contains(course.grade()) && course.gradePoint() != null).toList();
    BigDecimal credits = sumCredits(graded);
    if (credits.signum() == 0) {
      return null;
    }
    return graded.stream().map(course -> course.gradePoint().multiply(course.credits()))
        .reduce(BigDecimal.ZERO, BigDecimal::add).divide(credits, 2, RoundingMode.HALF_UP);
  }

  public static BigDecimal earnedCredits(List<CompletedCourse> courses) {
    return sumCredits(courses.stream().filter(CompletedCourse::isEarned).toList());
  }

  private static BigDecimal sumCredits(List<CompletedCourse> courses) {
    return courses.stream().map(CompletedCourse::credits).reduce(BigDecimal.ZERO, BigDecimal::add);
  }

  // 학점은 F와 NP를 뺀 취득 학점이다. 평점 평균은 과목이 없으면 null이다
  public record Summary(
      BigDecimal averageGrade, BigDecimal majorAverageGrade, BigDecimal earnedCredits, BigDecimal majorCredits, BigDecimal generalCredits) {
  }

  public record CompletedCourse(
      Term term, String courseNumber, String name, String category, String area, BigDecimal credits, String grade, BigDecimal gradePoint) {

    // F와 NP는 학점을 얻지 못한다
    @JsonIgnore
    public boolean isEarned() {
      return !NOT_EARNED.contains(grade);
    }
  }

  // 시간이 정해지지 않은 강의는 slots가 비어 있다
  public record CurrentCourse(
      String courseNumber, String section, String name, String category, BigDecimal credits, List<Slot> slots) {
  }

  // start와 end는 09:00 형식이다
  public record Slot(String day, String start, String end, String professor, String room) {
  }
}
