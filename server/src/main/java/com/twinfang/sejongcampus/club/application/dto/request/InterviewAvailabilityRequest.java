package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;

/** 면접할 수 있는 시간. 맞는 시간이 없으면 slots를 비우고 note에 언제가 괜찮은지 적는다 */
public record InterviewAvailabilityRequest(
    @NotNull(message = "면접할 수 있는 시간을 골라 주세요.") List<@NotNull(message = "면접할 수 있는 시간을 골라 주세요.") Instant> slots,
    @Size(max = 200, message = "200자까지 쓸 수 있어요.") String note) {

  public InterviewAvailabilityRequest {
    note = note == null || note.isBlank() ? null : note.strip();
  }

  @AssertTrue(message = "언제가 괜찮은지 적어 주세요.")
  public boolean isExplained() {
    return slots == null || !slots.isEmpty() || note != null;
  }
}
