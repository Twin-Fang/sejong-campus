package com.twinfang.sejongcampus.study.core;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.temporal.TemporalAdjusters;

/** 순위의 기간. 주는 월요일, 달은 1일에 바뀐다 */
public enum StudyPeriod {
  DAY, WEEK, MONTH;

  public LocalDate firstDay(LocalDate today) {
    return switch (this) {
      case DAY -> today;
      case WEEK -> today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
      case MONTH -> today.withDayOfMonth(1);
    };
  }
}
