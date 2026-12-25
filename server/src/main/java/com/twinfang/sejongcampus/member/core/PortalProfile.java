package com.twinfang.sejongcampus.member.core;

import java.util.List;

// 포털에서 받아 저장하는 값. 동의 화면에는 이 필드들과 포털 비밀번호(password), 두드림의 역량 점수(competency), 학사정보시스템의 성적과 시간표(academic), 질문 기록(questionHistory)을 함께 적는다
public record PortalProfile(String studentId, String name, String major, String grade, String enrollmentStatus) {

  public static final List<String> CONSENT_ITEMS = List.of("studentId", "name", "major", "grade", "enrollmentStatus", "password",
      "competency", "academic", "questionHistory");
}
