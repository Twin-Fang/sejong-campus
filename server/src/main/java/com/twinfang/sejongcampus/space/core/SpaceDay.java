package com.twinfang.sejongcampus.space.core;

import com.fasterxml.jackson.annotation.JsonFormat;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.Set;

// 하루의 여는 시간. FREE_USE는 예약 없이 쓰는 날(방학 중 S-Lounge)이고, start와 end는 OPEN일 때만 있다
public record SpaceDay(
    LocalDate date, State state, boolean vacation,
    @JsonFormat(pattern = "HH:mm") LocalTime start, @JsonFormat(pattern = "HH:mm") LocalTime end) {

  public enum State { OPEN, CLOSED, FREE_USE }

  private record Period(LocalDate from, LocalDate to) {
  }

  private static final LocalTime OPENS = LocalTime.of(10, 0);
  private static final LocalTime CLOSES = LocalTime.of(21, 0);
  private static final LocalTime CLOSES_EARLY = LocalTime.of(16, 0);
  // ponytail: 학사일정에서 옮겨 적은 값. 2027년 여름방학부터는 일정이 나오면 더한다
  private static final List<Period> VACATIONS = List.of(
      new Period(LocalDate.of(2026, 6, 23), LocalDate.of(2026, 8, 31)),
      new Period(LocalDate.of(2026, 12, 22), LocalDate.of(2027, 3, 1)));
  // ponytail: 빠진 공휴일은 학교 표가 모두 예약불가로 답해 예약되지 않고, 쉬는 날로 표시되지만 않는다. 수업 알림도 이 목록을 보므로 해마다 더한다
  private static final Set<LocalDate> HOLIDAYS = Set.of(
      LocalDate.of(2026, 12, 25), LocalDate.of(2027, 1, 1), LocalDate.of(2027, 2, 8), LocalDate.of(2027, 2, 9),
      LocalDate.of(2027, 3, 1), LocalDate.of(2027, 5, 5), LocalDate.of(2027, 5, 13),
      LocalDate.of(2027, 9, 14), LocalDate.of(2027, 9, 15), LocalDate.of(2027, 9, 16), LocalDate.of(2027, 10, 4),
      LocalDate.of(2027, 10, 11));

  public static boolean isHoliday(LocalDate date) {
    return HOLIDAYS.contains(date);
  }

  /** 그해의 공휴일을 적어 두었는지 */
  public static boolean hasHolidays(int year) {
    return HOLIDAYS.stream().anyMatch(date -> date.getYear() == year);
  }

  public static boolean isVacation(LocalDate date) {
    return VACATIONS.stream().anyMatch(it -> !date.isBefore(it.from()) && !date.isAfter(it.to()));
  }

  public static SpaceDay of(SpaceKind kind, LocalDate date) {
    boolean vacation = isVacation(date);
    boolean saturday = date.getDayOfWeek() == DayOfWeek.SATURDAY;
    if (date.getDayOfWeek() == DayOfWeek.SUNDAY || HOLIDAYS.contains(date) || (vacation && saturday)) {
      return new SpaceDay(date, State.CLOSED, vacation, null, null);
    }
    if (vacation && kind == SpaceKind.LOUNGE) {
      return new SpaceDay(date, State.FREE_USE, true, null, null);
    }
    return new SpaceDay(date, State.OPEN, vacation, OPENS, vacation || saturday ? CLOSES_EARLY : CLOSES);
  }

  // 여는 시간 안의 정각이고 아직 시작하지 않은 한 시간인지. 학교 표는 여는 시간 밖도 가능으로 보여 줄 때가 있다
  public boolean isBookableHour(LocalTime hour, LocalDate today, LocalTime now) {
    return state == State.OPEN && hour.getMinute() == 0 && hour.getSecond() == 0
        && !hour.isBefore(start) && hour.isBefore(end) && (date.isAfter(today) || hour.isAfter(now));
  }
}
