package com.twinfang.sejongcampus.emoticon.application.dto.request;

import com.twinfang.sejongcampus.emoticon.core.EmoticonPackStatus;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record EmoticonPackStatusRequest(
    @NotNull(message = "처리할 상태를 골라 주세요.") EmoticonPackStatus status,
    @Size(max = 200, message = "이유는 200자까지 쓸 수 있어요.") String rejectReason,
    @NotNull(message = "화면을 새로 고친 뒤 다시 시도해 주세요.") Long version) {

  @AssertTrue(message = "돌려보내는 이유를 적어 주세요.")
  public boolean isReasoned() {
    return status != EmoticonPackStatus.REJECTED || (rejectReason != null && !rejectReason.isBlank());
  }
}
