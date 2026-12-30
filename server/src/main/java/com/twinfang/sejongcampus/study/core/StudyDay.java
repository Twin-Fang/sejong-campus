package com.twinfang.sejongcampus.study.core;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;

/** 공부 시간을 세는 하루. 한국 시각 05:00에 바뀐다 */
public final class StudyDay {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int START_HOUR = 5;

  private StudyDay() {
  }

  public static LocalDate at(Instant instant) {
    return instant.atZone(SEOUL).minusHours(START_HOUR).toLocalDate();
  }

  public static Instant startOf(LocalDate day) {
    return day.atTime(START_HOUR, 0).atZone(SEOUL).toInstant();
  }
}
