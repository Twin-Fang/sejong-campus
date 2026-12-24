package com.twinfang.sejongcampus.club.core;

import java.time.LocalDate;

public enum RecruitStatus {
  UPCOMING,
  OPEN,
  CLOSED;

  /** 끝나는 날이 없으면 언제든 지원할 수 있는 모집이다 */
  public static RecruitStatus of(LocalDate startsOn, LocalDate endsOn, LocalDate today) {
    if (startsOn.isAfter(today)) {
      return UPCOMING;
    }
    return endsOn != null && endsOn.isBefore(today) ? CLOSED : OPEN;
  }
}
