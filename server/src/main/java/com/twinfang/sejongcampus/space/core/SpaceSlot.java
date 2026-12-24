package com.twinfang.sejongcampus.space.core;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.stream.IntStream;

// 예약하려는 방과 시간. hours는 1이나 2다
public record SpaceSlot(SpaceKind kind, String room, LocalDate date, LocalTime start, int hours) {

  public List<LocalTime> startTimes() {
    return IntStream.range(0, hours).mapToObj(start::plusHours).toList();
  }

  public LocalTime end() {
    return start.plusHours(hours);
  }
}
