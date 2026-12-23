package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.time.LocalDate;
import java.util.UUID;

public record NoticeSummaryResponse(UUID id, String source, Interest category, String title, String department, LocalDate publishedAt,
    LocalDate applyStart, LocalDate applyEnd,
    String url) {

  public static NoticeSummaryResponse from(Notice notice) {
    return new NoticeSummaryResponse(notice.getId(), notice.getSource(), notice.getCategory(), notice.getTitle(), notice.getDepartment(),
        notice.getPublishedAt(), notice.getApplyStart(), notice.getApplyEnd(), notice.getUrl());
  }
}
