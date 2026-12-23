package com.twinfang.sejongcampus.review.application.dto.request;

import com.twinfang.sejongcampus.review.core.ReviewStatus;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;

public record ReviewStatusRequest(@NotNull ReviewStatus status) {

  @AssertTrue(message = "수정함이나 문제없음으로만 바꿀 수 있어요.")
  public boolean isHandled() {
    return status != ReviewStatus.OPEN;
  }
}
