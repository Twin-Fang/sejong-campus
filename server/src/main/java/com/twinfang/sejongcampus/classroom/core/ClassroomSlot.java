package com.twinfang.sejongcampus.classroom.core;

import java.time.LocalDate;
import java.time.LocalTime;

// 찾거나 예약하려는 날짜와 시간, 인원
public record ClassroomSlot(LocalDate date, LocalTime start, LocalTime end, int people) {

  private static final int UNIT_MINUTES = 30;

  // 학교는 다음 날부터 30분 단위로 신청을 받는다
  public boolean isBookable(LocalDate today) {
    return date.isAfter(today) && start.isBefore(end) && isOnUnit(start) && isOnUnit(end);
  }

  private static boolean isOnUnit(LocalTime time) {
    return time.getMinute() % UNIT_MINUTES == 0 && time.getSecond() == 0;
  }
}
