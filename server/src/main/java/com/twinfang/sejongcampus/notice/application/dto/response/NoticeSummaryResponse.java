package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.core.ApplyPeriod;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.time.LocalDate;
import java.util.UUID;

public record NoticeSummaryResponse(UUID id, String title, Interest category, String source, String organization, LocalDate postedAt,
    LocalDate applyStart, LocalDate applyEnd, String applyEndTime, Status status, String url) {

  public enum Status { CURRENT, EXPIRED }

  // 본문을 빼고 필요한 열만 읽는 조회(CampusRepository)에서도 쓴다
  public NoticeSummaryResponse(UUID id, String title, Interest category, String source, String department, LocalDate publishedAt,
      LocalDate applyStart, LocalDate applyEnd, String applyEndTime, String url) {
    this(id, title, category, source, department.isBlank() ? source : department, publishedAt, applyStart, applyEnd,
        applyEndTime, ApplyPeriod.isClosed(applyEnd, applyEndTime) ? Status.EXPIRED : Status.CURRENT, url);
  }

  public static NoticeSummaryResponse from(Notice notice) {
    return new NoticeSummaryResponse(notice.getId(), notice.getTitle(), notice.getCategory(), notice.getSource(),
        notice.getDepartment(), notice.getPublishedAt(), notice.getApplyStart(), notice.getApplyEnd(), notice.getApplyEndTime(),
        notice.getUrl());
  }
}
