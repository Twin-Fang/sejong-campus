package com.twinfang.sejongcampus.todo.core;

import java.time.DayOfWeek;
import java.util.Arrays;
import java.util.Collection;
import java.util.List;

/** 반복하는 요일. DB에는 월요일이 1, 일요일이 64인 비트의 합으로 둔다. 비어 있으면 한 번만 한다 */
public final class RepeatDays {

  public static final int ONCE = 0;

  private RepeatDays() {
  }

  public static int toBits(Collection<DayOfWeek> days) {
    return days.stream().distinct().mapToInt(RepeatDays::bit).sum();
  }

  public static List<DayOfWeek> toDays(int bits) {
    return Arrays.stream(DayOfWeek.values()).filter(day -> (bits & bit(day)) != 0).toList();
  }

  private static int bit(DayOfWeek day) {
    return 1 << day.ordinal();
  }
}
