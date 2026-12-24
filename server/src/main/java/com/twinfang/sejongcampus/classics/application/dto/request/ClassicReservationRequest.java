package com.twinfang.sejongcampus.classics.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.time.LocalDate;

public record ClassicReservationRequest(
    @NotBlank(message = "책을 골라 주세요.") String bookCode,
    @NotBlank(message = "시험 시간을 골라 주세요.") String examId,
    @NotNull(message = "날짜를 골라 주세요.") LocalDate date) {
}
