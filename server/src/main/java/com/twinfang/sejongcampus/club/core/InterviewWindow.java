package com.twinfang.sejongcampus.club.core;

import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.constraints.NotNull;
import java.time.LocalDate;
import java.time.LocalTime;

/** 면접하는 날 하루의 시작과 끝. DB에 JSON으로 저장한다 */
public record InterviewWindow(
    @NotNull(message = "면접하는 날을 골라 주세요.") LocalDate day,
    @NotNull(message = "시작하는 시간을 골라 주세요.") @JsonFormat(pattern = "HH:mm") LocalTime startsTime,
    @NotNull(message = "끝나는 시간을 골라 주세요.") @JsonFormat(pattern = "HH:mm") LocalTime endsTime) {
}
