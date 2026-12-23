package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.entity.NoticeAttachment;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public record NoticeDetailResponse(UUID id, String title, Interest category, String source, String organization, LocalDate postedAt,
    LocalDate applyStart, LocalDate applyEnd, NoticeSummaryResponse.Status status, String url, String content,
    List<NoticeAttachment> attachments) {

  public static NoticeDetailResponse from(Notice notice) {
    NoticeSummaryResponse summary = NoticeSummaryResponse.from(notice);
    return new NoticeDetailResponse(summary.id(), summary.title(), summary.category(), summary.source(), summary.organization(),
        summary.postedAt(), summary.applyStart(), summary.applyEnd(), summary.status(), summary.url(), notice.getContent(),
        notice.getAttachments());
  }
}
