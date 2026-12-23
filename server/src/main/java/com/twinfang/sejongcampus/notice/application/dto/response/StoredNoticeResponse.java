package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.time.LocalDate;
import java.util.UUID;

public record StoredNoticeResponse(UUID id, String source, String title, String content, LocalDate publishedAt, Interest category,
    LocalDate applyStart, LocalDate applyEnd) {

  public static StoredNoticeResponse from(Notice notice) {
    return new StoredNoticeResponse(notice.getId(), notice.getSource(), notice.getTitle(), notice.getContent(),
        notice.getPublishedAt(), notice.getCategory(), notice.getApplyStart(), notice.getApplyEnd());
  }
}
