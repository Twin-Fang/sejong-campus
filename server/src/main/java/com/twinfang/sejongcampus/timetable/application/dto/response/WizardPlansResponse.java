package com.twinfang.sejongcampus.timetable.application.dto.response;

import com.twinfang.sejongcampus.timetable.core.Lecture;
import java.math.BigDecimal;
import java.util.List;

// plans가 비면 problems에 만들 수 없는 까닭이 있다
public record WizardPlansResponse(List<Plan> plans, List<String> problems) {

  // rating은 강의평이 있는 강의의 평균 별점이고 하나도 없으면 null이다
  public record Plan(List<Lecture> lectures, BigDecimal credits, String title, String description, String firstClass, BigDecimal rating) {
  }
}
