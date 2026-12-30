package com.twinfang.sejongcampus.exam.application.dto.request;

import com.twinfang.sejongcampus.exam.core.ExamRefundReason;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

// detail은 reason이 OTHER일 때 직접 적은 이유다
public record ExamRefundRequest(@NotNull ExamRefundReason reason, @Size(max = 200, message = "200자 이하로 적어 주세요.") String detail) {

  @AssertTrue(message = "환불을 요청하는 이유를 적어 주세요.")
  public boolean isDetailWritten() {
    return reason != ExamRefundReason.OTHER || detail != null && !detail.isBlank();
  }
}
