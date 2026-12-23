package com.twinfang.sejongcampus.admin.application.dto.response;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

public record DashboardResponse(long memberCount, long todayMemberCount, long noticeCount, long todayNoticeCount,
    long suspendedCount,
    Instant lastCollectedAt, boolean workerUp, List<Daily> daily) {

  // notices는 학교에 게시된 날짜로 센다. visitors는 그날 접속한 학생 수, questions는 AI가 답한 질문 수다
  public record Daily(LocalDate date, long members, long notices, long visitors, long questions) {
  }
}
