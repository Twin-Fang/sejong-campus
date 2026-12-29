package com.twinfang.sejongcampus.quiz.application.dto.request;

import com.twinfang.sejongcampus.community.core.ReportAction;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** reason은 숨기거나 방을 닫을 때만 적는다. 만든 학생이나 방장에게 보인다 */
public record QuizModerationRequest(@NotNull ReportAction action,
    @Size(max = 100, message = "까닭은 100자까지 적을 수 있어요.") String reason) {

  @AssertTrue(message = "까닭을 적어 주세요.")
  public boolean isReasonWritten() {
    return action != ReportAction.HIDE || (reason != null && !reason.isBlank());
  }
}
