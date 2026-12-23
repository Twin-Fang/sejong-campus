package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.time.LocalDate;
import java.util.UUID;

public record NoticeSummaryResponse(UUID id, String category, String title, String department, LocalDate publishedAt,
    String url) {

  public static NoticeSummaryResponse from(Notice notice) {
    return new NoticeSummaryResponse(notice.getId(), notice.getCategory(), notice.getTitle(), notice.getDepartment(),
        notice.getPublishedAt(), notice.getUrl());
  }
}
