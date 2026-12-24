package com.twinfang.sejongcampus.evaluation.core;

import java.util.List;

// 이번 학기 과목 하나에 남은 일. 교수가 둘이면 강의평가도 둘이고, 강의평가 대상이 아닌 과목은 surveys가 비어 있다
public record EvaluationCourse(String courseNumber, String section, String name, List<Survey> surveys, OpinionState opinion) {

  public record Survey(String instructor, boolean done) {
  }

  // UNKNOWN은 학교에서 상태를 읽지 못한 것이다. 두 번 보낼 수 있어 등록하지 않는다
  public enum OpinionState {
    DONE, LEFT, UNKNOWN
  }
}
