package com.twinfang.sejongcampus.meet.core;

import java.time.LocalDate;

/** 약속으로 정했거나 추천하는 시간. 시각은 10:00 형식이고 끝은 24:00일 수 있다 */
public record MeetTime(LocalDate date, String startTime, String endTime) {

  public static MeetTime of(LocalDate date, int startMinute, int endMinute) {
    return new MeetTime(date, format(startMinute), format(endMinute));
  }

  public static String format(int minute) {
    return "%02d:%02d".formatted(minute / 60, minute % 60);
  }

  public static int toMinute(String time) {
    return Integer.parseInt(time.substring(0, 2)) * 60 + Integer.parseInt(time.substring(3));
  }
}
