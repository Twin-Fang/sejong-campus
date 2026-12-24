package com.twinfang.sejongcampus.timetable.application.dto.response;

import java.math.BigDecimal;
import java.util.List;

// 마법사의 시작 화면. known이 false면 입학년도나 학과의 편람 자료가 없어 전공 과목만 추천했다
// verified는 학교 성적으로 이미 들은 과목을 뺐다는 뜻이고, scheduled는 시간이 정해진 강의가 절반을 넘는다는 뜻이다
public record WizardResponse(int grade, boolean known, boolean verified, boolean scheduled, int price,
    List<Course> required, List<Course> suggested) {

  public record Course(String courseNumber, String name, BigDecimal credits, String category, String reason) {
  }
}
