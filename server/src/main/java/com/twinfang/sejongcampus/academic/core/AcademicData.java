package com.twinfang.sejongcampus.academic.core;

import java.math.BigDecimal;
import java.util.List;

// 학사정보시스템에서 받은 본인의 성적과 이번 학기 수강 내역
public record AcademicData(Summary summary, List<CompletedCourse> completedCourses, Term currentTerm, List<CurrentCourse> currentCourses) {

  // 학점은 F와 NP를 뺀 취득 학점이다. 평점 평균은 과목이 없으면 null이다
  public record Summary(
      BigDecimal averageGrade, BigDecimal majorAverageGrade, BigDecimal earnedCredits, BigDecimal majorCredits, BigDecimal generalCredits) {
  }

  public record CompletedCourse(
      Term term, String courseNumber, String name, String category, String area, BigDecimal credits, String grade, BigDecimal gradePoint) {
  }

  // 시간이 정해지지 않은 강의는 slots가 비어 있다
  public record CurrentCourse(
      String courseNumber, String section, String name, String category, BigDecimal credits, List<Slot> slots) {
  }

  // start와 end는 09:00 형식이다
  public record Slot(String day, String start, String end, String professor, String room) {
  }
}
