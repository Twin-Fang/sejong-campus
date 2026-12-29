package com.twinfang.sejongcampus.quiz.application.dto.response;

import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 만든 학생만 받는다. missing은 완성하려면 채워야 하는 것이고 number가 null이면 퀴즈 전체에 관한 것이다. hiddenReason이 있으면 관리자가 숨긴 퀴즈다 */
public record QuizResponse(UUID id, String title, List<QuizQuestion> questions, boolean completed, List<Missing> missing, String hiddenReason,
    Instant lastOpenedAt, Instant updatedAt) {

  public record Missing(Integer number, String message) {
  }
}
