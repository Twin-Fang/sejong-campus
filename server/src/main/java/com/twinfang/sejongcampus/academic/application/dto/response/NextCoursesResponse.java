package com.twinfang.sejongcampus.academic.application.dto.response;

import com.twinfang.sejongcampus.academic.core.OfferedSection;
import com.twinfang.sejongcampus.academic.core.Term;
import java.util.List;

// 아직 듣지 않은 필수과목 가운데 다음 학기 개설 강의에 있는 것. 학교가 다음 학기 강의를 아직 올리지 않았거나 받지 못했으면 term이 null이다
public record NextCoursesResponse(Term term, List<OfferedCourse> courses) {

  public record OfferedCourse(String courseNumber, List<OfferedSection> sections) {
  }
}
