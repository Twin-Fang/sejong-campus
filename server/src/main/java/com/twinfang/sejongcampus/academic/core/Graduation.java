package com.twinfang.sejongcampus.academic.core;

import java.math.BigDecimal;
import java.util.List;

// 학교의 졸업요건자가진단 결과. 학점에는 지금 듣는 과목도 들어 있다
public record Graduation(List<Credit> credits, List<Certification> certifications, List<RequiredGroup> requiredGroups) {

  public record Credit(String name, BigDecimal required, BigDecimal earned, BigDecimal lacking) {

    public Credit withEarned(BigDecimal earned) {
      return new Credit(name, required, earned, required.subtract(earned).max(BigDecimal.ZERO));
    }
  }

  // status는 합격, 불합격, 미신청처럼 학교가 적은 글 그대로다
  public record Certification(String name, String status) {
  }

  // courses 가운데 requiredCount개를 들어야 한다
  public record RequiredGroup(String category, int requiredCount, List<RequiredCourse> courses) {
  }

  public record RequiredCourse(String courseNumber, String name) {
  }
}
