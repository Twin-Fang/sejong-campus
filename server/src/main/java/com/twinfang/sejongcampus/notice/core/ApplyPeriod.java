package com.twinfang.sejongcampus.notice.core;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;

public record ApplyPeriod(LocalDate start, LocalDate end) {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final DateTimeFormatter MINUTE = DateTimeFormatter.ofPattern("HH:mm");

  public static ApplyPeriod from(AnalysisResult analysis) {
    return new ApplyPeriod(
        analysis.applyStart() == null ? null : LocalDate.parse(analysis.applyStart().date()),
        analysis.applyEnd() == null ? null : LocalDate.parse(analysis.applyEnd().date()));
  }

  // 마감 시각을 모르면(null) 그날이 끝날 때까지 신청할 수 있다. 시각은 HH:mm 글자라 글자끼리 견준다
  public static boolean isClosed(LocalDate end, String endTime) {
    LocalDateTime now = LocalDateTime.now(SEOUL);
    LocalDate today = now.toLocalDate();
    return end != null
        && (end.isBefore(today) || end.equals(today) && endTime != null && endTime.compareTo(minuteOf(now)) < 0);
  }

  public static String minuteOf(LocalDateTime time) {
    return time.format(MINUTE);
  }
}
