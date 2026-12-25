package com.twinfang.sejongcampus.meet.application.dto.request;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import java.time.LocalDate;

public record MeetConfirmRequest(
    @NotNull LocalDate date,
    @NotNull @Pattern(regexp = MeetRequest.START_TIME, message = MeetRequest.TIME_MESSAGE) String startTime,
    @NotNull @Pattern(regexp = MeetRequest.END_TIME, message = MeetRequest.TIME_MESSAGE) String endTime) {
}
