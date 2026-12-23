package com.twinfang.sejongcampus.academic.application.dto.response;

import com.twinfang.sejongcampus.academic.core.AcademicData.CompletedCourse;
import com.twinfang.sejongcampus.academic.core.AcademicData.CurrentCourse;
import com.twinfang.sejongcampus.academic.core.AcademicData.Summary;
import com.twinfang.sejongcampus.academic.core.Term;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

// 동의했지만 아직 받지 못했으면 result가 null이다. semesters는 최근 학기부터 온다
public record AcademicResponse(boolean consented, Result result) {

  public record Result(
      Summary summary, List<Semester> semesters, Term currentTerm, List<CurrentCourse> currentCourses, Instant fetchedAt) {
  }

  // 평점이 있는 과목이 없으면 averageGrade가 null이다
  public record Semester(Term term, BigDecimal averageGrade, BigDecimal credits, List<CompletedCourse> courses) {
  }
}
