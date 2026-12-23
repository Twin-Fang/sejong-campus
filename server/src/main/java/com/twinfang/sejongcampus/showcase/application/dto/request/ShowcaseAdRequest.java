package com.twinfang.sejongcampus.showcase.application.dto.request;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import java.time.LocalDate;

public record ShowcaseAdRequest(
    @NotNull(message = "광고를 시작하는 날을 골라 주세요.") LocalDate startsOn,
    @NotNull(message = "광고가 끝나는 날을 골라 주세요.") LocalDate endsOn) {

  @AssertTrue(message = "끝나는 날은 시작하는 날과 같거나 뒤여야 해요.")
  public boolean isOrdered() {
    return startsOn == null || endsOn == null || !endsOn.isBefore(startsOn);
  }
}
