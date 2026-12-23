package com.twinfang.sejongcampus.academic.core;

import java.util.List;

// AI가 정리한 졸업까지의 할 일. document는 AI에 보낸 자료다
public record GraduationPlan(String document, String headline, List<Step> steps) {

  public record Step(String title, String reason) {
  }
}
