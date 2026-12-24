package com.twinfang.sejongcampus.evaluation.application.dto.response;

import java.util.List;

// 강의평으로 만든 초안. 근거가 없는 문항은 answers에 없고, 근거가 없는 의견은 빈 글자다
public record EvaluationDraftResponse(List<Survey> surveys, String good, String improve) {

  public record Survey(String instructor, List<Answer> answers) {
  }

  public record Answer(int number, String value) {
  }
}
