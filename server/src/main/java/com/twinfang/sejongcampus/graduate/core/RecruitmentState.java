package com.twinfang.sejongcampus.graduate.core;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult.ApplyDate;
import com.twinfang.sejongcampus.graduate.core.GraduateSchoolResult.Recruitment;
import com.twinfang.sejongcampus.notice.core.ApplyPeriod;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.stream.Stream;

// UNKNOWN은 접수 기간을 원문에서 읽지 못해 접수 중인지 알 수 없는 모집이다
public enum RecruitmentState {
  OPEN, NOT_YET, CLOSED, UNKNOWN;

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  public static RecruitmentState of(Recruitment recruitment) {
    LocalDate today = LocalDate.now(SEOUL);
    LocalDate start = dateOf(recruitment.applyStart());
    LocalDate end = dateOf(recruitment.applyEnd());
    if (start != null && start.isAfter(today)) {
      return NOT_YET;
    }
    if (end != null) {
      return ApplyPeriod.isClosed(end, recruitment.applyEnd().time()) ? CLOSED : OPEN;
    }
    // 마감일을 몰라도 전형일이나 발표일이 지났으면 접수가 끝난 모집이다
    boolean isOver = Stream.of(recruitment.examDate(), recruitment.resultDate())
        .anyMatch(date -> date != null && dateOf(date).isBefore(today));
    return isOver ? CLOSED : UNKNOWN;
  }

  private static LocalDate dateOf(ApplyDate date) {
    return date == null ? null : LocalDate.parse(date.date());
  }
}
