package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.time.LocalDate;
import java.util.UUID;

// 워커가 규칙을 다시 적용할 때 비교하는 값이라 규칙으로 읽은 값을 준다
public record StoredNoticeResponse(UUID id, String source, String title, String content, LocalDate publishedAt, Interest category,
    LocalDate applyStart, LocalDate applyEnd) {

  public static StoredNoticeResponse from(Notice notice) {
    return new StoredNoticeResponse(notice.getId(), notice.getSource(), notice.getTitle(), notice.getContent(),
        notice.getPublishedAt(), notice.getRuleCategory(), notice.getRuleApplyStart(), notice.getRuleApplyEnd());
  }
}
