package com.twinfang.sejongcampus.study.application.dto.response;

import java.time.LocalDate;
import java.time.YearMonth;
import java.util.List;

/** 한 달의 기록. 하루나 달의 경계를 넘긴 기록은 겹치는 만큼만 days와 totalSeconds에 센다 */
public record StudyRecordsResponse(YearMonth month, long totalSeconds, List<Day> days, List<StudySessionResponse> sessions) {

  public record Day(LocalDate date, long seconds) {
  }
}
