package com.twinfang.sejongcampus.coursereview.application.dto.response;

import java.util.List;

// 학교에서 수강 내역을 아직 받지 않았으면 received가 false다
public record WritableCoursesResponse(boolean received, List<TakenCourse> courses) {

  public record TakenCourse(String courseNumber, String name, String termName, boolean reviewed) {
  }
}
