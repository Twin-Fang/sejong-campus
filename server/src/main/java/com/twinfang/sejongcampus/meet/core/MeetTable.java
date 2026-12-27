package com.twinfang.sejongcampus.meet.core;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.stream.IntStream;

/** 되는 시간을 칠하는 표. 한 칸은 30분이고 시작 시각으로 가리킨다 */
public record MeetTable(List<LocalDate> dates, int startMinute, int endMinute) {

  public static final int SLOT_MINUTES = 30;

  public List<LocalDateTime> slots() {
    return dates.stream().flatMap(date -> slotsOf(date).stream()).toList();
  }

  public List<LocalDateTime> slotsOf(LocalDate date) {
    return IntStream.iterate(startMinute, minute -> minute < endMinute, minute -> minute + SLOT_MINUTES)
        .mapToObj(minute -> date.atStartOfDay().plusMinutes(minute)).toList();
  }

  public boolean contains(LocalDate date, int start, int end) {
    return dates.contains(date) && startMinute <= start && start < end && end <= endMinute;
  }
}
