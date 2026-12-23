package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.UUID;

public record NoticeSummaryResponse(UUID id, String title, Interest category, String source, String organization, LocalDate postedAt,
    LocalDate applyStart, LocalDate applyEnd, Status status, String url) {

  public enum Status { CURRENT, EXPIRED }

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  public static NoticeSummaryResponse from(Notice notice) {
    String organization = notice.getDepartment().isBlank() ? notice.getSource() : notice.getDepartment();
    boolean expired = notice.getApplyEnd() != null && notice.getApplyEnd().isBefore(LocalDate.now(SEOUL));
    return new NoticeSummaryResponse(notice.getId(), notice.getTitle(), notice.getCategory(), notice.getSource(), organization,
        notice.getPublishedAt(), notice.getApplyStart(), notice.getApplyEnd(), expired ? Status.EXPIRED : Status.CURRENT,
        notice.getUrl());
  }
}
