package com.twinfang.sejongcampus.club.core;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;

public enum RecruitStatus {
  UPCOMING,
  OPEN,
  CLOSED;

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  /** 마감 시각이 되면 바로 끝난다. endsAt이 없으면 언제든 지원할 수 있는 모집이다 */
  public static RecruitStatus of(Instant startsAt, Instant endsAt, Instant now) {
    if (startsAt.isAfter(now)) {
      return UPCOMING;
    }
    return endsAt != null && !endsAt.isAfter(now) ? CLOSED : OPEN;
  }

  /** 시각이 없으면 그날 0시부터다 */
  public static Instant startsAt(LocalDate day, LocalTime time) {
    return day == null ? null : day.atTime(time == null ? LocalTime.MIDNIGHT : time).atZone(SEOUL).toInstant();
  }

  /** 시각이 없으면 그날이 다 지날 때까지다. ClubMemberRepository의 SQL도 같은 때를 쓴다 */
  public static Instant endsAt(LocalDate day, LocalTime time) {
    return day == null ? null : (time == null ? day.plusDays(1).atStartOfDay() : day.atTime(time)).atZone(SEOUL).toInstant();
  }
}
