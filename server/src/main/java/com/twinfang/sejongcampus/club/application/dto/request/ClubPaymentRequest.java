package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.ClubPaymentStatus;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** PAID는 냈다고 표시하고, AGAIN은 까닭과 함께 캡처를 다시 요청하고, WAITING은 표시한 것을 되돌린다 */
public record ClubPaymentRequest(
    @NotNull(message = "참가비 상태를 골라 주세요.") ClubPaymentStatus status,
    @Size(max = 50, message = "까닭은 50자까지 쓸 수 있어요.") String reason) {

  @AssertTrue(message = "참가비 상태를 다시 골라 주세요.")
  public boolean isMarkable() {
    return status != ClubPaymentStatus.UNPAID;
  }

  @AssertTrue(message = "왜 다시 올려야 하는지 골라 주세요.")
  public boolean isExplained() {
    return status != ClubPaymentStatus.AGAIN || (reason != null && !reason.isBlank());
  }
}
