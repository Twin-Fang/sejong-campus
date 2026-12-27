package com.twinfang.sejongcampus.coursereview.application.dto.response;

import com.twinfang.sejongcampus.academic.core.Term;
import java.util.List;

// 학교에서 수강 내역을 아직 받지 않았으면 received가 false다. terms는 강의평에 고를 수 있는 학기이고 최근 학기부터 온다
public record WritableCoursesResponse(boolean received, List<TakenCourse> courses, List<Term> terms) {

  public record TakenCourse(String courseNumber, String name, String termName, boolean reviewed, Term term) {
  }
}
