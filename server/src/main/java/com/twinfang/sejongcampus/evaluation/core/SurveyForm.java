package com.twinfang.sejongcampus.evaluation.core;

import java.util.List;

// 학교가 준 강의평가 문항. 수업 종류마다 달라 그대로 옮긴다. written은 글로 답하는 문항이다
public record SurveyForm(String instructor, List<Question> questions, List<String> written) {

  // options는 점수가 높은 답부터다
  public record Question(int number, String text, List<Option> options) {
  }

  public record Option(String value, String label) {
  }
}
