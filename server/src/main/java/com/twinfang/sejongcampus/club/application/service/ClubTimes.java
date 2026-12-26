package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.Locale;

/** 행사와 투표의 시간을 확인하고 적는다 */
public final class ClubTimes {

  public static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private static final DateTimeFormatter TEXT = DateTimeFormatter.ofPattern("M월 d일 (E) HH:mm", Locale.KOREAN).withZone(SEOUL);
  private static final Duration LONGEST = Duration.ofDays(365 * 3);

  private ClubTimes() {
  }

  /** 지난 시간은 저장된 값을 그대로 둘 때만 받는다. 너무 먼 시간은 DB가 저장하지 못한다 */
  public static void requireUpcoming(Instant time, Instant saved) {
    if (time == null || isSame(time, saved)) {
      return;
    }
    Instant now = Instant.now();
    if (!time.isAfter(now)) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "지금보다 뒤의 시간을 골라 주세요.");
    }
    if (time.isAfter(now.plus(LONGEST))) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "3년 안의 시간을 골라 주세요.");
    }
  }

  // 화면을 거치면 1초보다 작은 값이 잘린다
  public static boolean isSame(Instant one, Instant other) {
    return one == null || other == null ? one == other
        : one.truncatedTo(ChronoUnit.SECONDS).equals(other.truncatedTo(ChronoUnit.SECONDS));
  }

  public static String format(Instant time) {
    return TEXT.format(time);
  }
}
