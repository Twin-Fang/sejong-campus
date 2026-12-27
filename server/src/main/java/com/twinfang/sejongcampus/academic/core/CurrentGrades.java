package com.twinfang.sejongcampus.academic.core;

import com.twinfang.sejongcampus.academic.core.AcademicData.CompletedCourse;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

// 학교에서 읽은 이번 학기 성적. 저장하지 않는다. 성적 조회 기간이 아니면 open이 false이고 courses가 비어 있다
// averageGrade와 earnedCredits는 공개된 과목 countedCourses개로 계산한다. 평점이 있는 과목이 없으면 averageGrade가 null이다
public record CurrentGrades(
    boolean open, Term term, LocalDate from, LocalDate to, BigDecimal averageGrade, BigDecimal earnedCredits, int countedCourses,
    List<Course> courses) {

  // 당학기 성적 응답에 평점 칸이 있는지 확인하지 못해 등급을 4.5 만점 평점으로 바꾼다
  private static final Map<String, BigDecimal> GRADE_POINTS = Map.ofEntries(
      Map.entry("A+", new BigDecimal("4.5")), Map.entry("A0", new BigDecimal("4.0")),
      Map.entry("B+", new BigDecimal("3.5")), Map.entry("B0", new BigDecimal("3.0")),
      Map.entry("C+", new BigDecimal("2.5")), Map.entry("C0", new BigDecimal("2.0")),
      Map.entry("D+", new BigDecimal("1.5")), Map.entry("D0", new BigDecimal("1.0")),
      Map.entry("F", BigDecimal.ZERO), Map.entry("FA", BigDecimal.ZERO));

  public static CurrentGrades closed(Term term, LocalDate from, LocalDate to) {
    return new CurrentGrades(false, term, from, to, null, BigDecimal.ZERO, 0, List.of());
  }

  public static CurrentGrades of(Term term, LocalDate from, LocalDate to, List<Course> courses) {
    List<CompletedCourse> posted = courses.stream()
        .filter(course -> course.state() == State.POSTED && course.credits() != null)
        .map(course -> new CompletedCourse(term, course.courseNumber(), course.name(), course.category(), "", course.credits(),
            course.grade(), GRADE_POINTS.get(course.grade())))
        .toList();
    return new CurrentGrades(
        true, term, from, to, AcademicData.averageGrade(posted), AcademicData.earnedCredits(posted), posted.size(), courses);
  }

  // POSTED가 아니면 grade와 score가 null이고 items가 비어 있다
  public record Course(
      String courseNumber, String name, String category, BigDecimal credits, State state, String grade, BigDecimal score, List<Item> items) {
  }

  // score는 100점 만점이고 weight는 총점에 들어가는 비율(%)이다
  public record Item(String name, BigDecimal weight, BigDecimal score) {
  }

  public enum State {
    POSTED, NOT_POSTED, EVALUATION_REQUIRED
  }
}
