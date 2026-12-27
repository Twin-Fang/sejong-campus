package com.twinfang.sejongcampus.meet.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.List;

/** 약속 만들기와 고치기. 날짜는 띄엄띄엄 고를 수 있고, 시각은 한국 시간의 30분 단위다 */
public record MeetRequest(
    @NotBlank(message = "약속 이름을 적어 주세요.") @Size(max = 30, message = "약속 이름은 30자까지 쓸 수 있어요.") String name,
    @NotEmpty(message = "날짜를 하루 이상 골라 주세요.") @Size(max = 14, message = "날짜는 14일까지 고를 수 있어요.") List<@NotNull LocalDate> dates,
    @NotNull @Pattern(regexp = START_TIME, message = TIME_MESSAGE) String startTime,
    @NotNull @Pattern(regexp = END_TIME, message = TIME_MESSAGE) String endTime) {

  static final String START_TIME = "([01]\\d|2[0-3]):[03]0";
  static final String END_TIME = START_TIME + "|24:00";
  static final String TIME_MESSAGE = "시간은 30분 단위로 고를 수 있어요.";

  public MeetRequest {
    name = name == null ? null : name.strip();
  }
}
