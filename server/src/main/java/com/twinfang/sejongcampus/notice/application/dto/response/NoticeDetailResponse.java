package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.entity.NoticeAttachment;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public record NoticeDetailResponse(UUID id, String source, Interest category, String title, String content, String department,
    LocalDate publishedAt, LocalDate applyStart, LocalDate applyEnd, String url, List<NoticeAttachment> attachments) {

  public static NoticeDetailResponse from(Notice notice) {
    return new NoticeDetailResponse(notice.getId(), notice.getSource(), notice.getCategory(), notice.getTitle(), notice.getContent(),
        notice.getDepartment(), notice.getPublishedAt(), notice.getApplyStart(), notice.getApplyEnd(), notice.getUrl(), notice.getAttachments());
  }
}
