package com.twinfang.sejongcampus.studentnews.application.dto.request;

import com.twinfang.sejongcampus.studentnews.core.StudentNewsAction;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** version은 관리자가 본 내용의 것이다 */
public record StudentNewsActionRequest(
    @NotNull(message = "할 일을 골라 주세요.") StudentNewsAction action,
    @Size(max = 200, message = "까닭은 200자까지 쓸 수 있어요.") String reason,
    @NotNull(message = "화면을 새로 고친 뒤 다시 시도해 주세요.") Long version) {

  public StudentNewsActionRequest {
    reason = reason == null || reason.isBlank() || (action != null && !action.isReasoned()) ? null : reason.strip();
  }

  @AssertTrue(message = "까닭을 적어 주세요.")
  public boolean isExplained() {
    return action == null || !action.isReasoned() || reason != null;
  }
}
