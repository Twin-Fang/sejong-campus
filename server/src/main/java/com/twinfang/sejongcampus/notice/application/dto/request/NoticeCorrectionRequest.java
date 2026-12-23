package com.twinfang.sejongcampus.notice.application.dto.request;

import com.twinfang.sejongcampus.member.core.Interest;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import java.time.LocalDate;

public record NoticeCorrectionRequest(@NotNull(message = "분야를 골라 주세요.") Interest category, LocalDate applyStart, LocalDate applyEnd) {

  @AssertTrue(message = "마감일을 시작일 뒤로 골라 주세요.")
  public boolean isPeriodOrdered() {
    return applyStart == null || applyEnd == null || !applyStart.isAfter(applyEnd);
  }
}
